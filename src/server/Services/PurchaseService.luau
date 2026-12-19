--!strict
-- Zakupy Developer Products (04_Rzemioslo_i_Postac.md §7). Roblox może wywołać ProcessReceipt kilka razy dla
-- tego samego zakupu (także na innym serwerze) — dlatego PurchaseId zapisujemy w processedReceipts i zwracamy
-- PurchaseGranted dopiero, gdy zakup jest już w zapisanych danych.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(script.Parent.PlayerDataService)
local Products = require(ReplicatedStorage.Shared.Config.Products)
local AccountConfig = require(ReplicatedStorage.Shared.Config.Account)
local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local SAVE_TIMEOUT = 20 -- sekundy czekania na zapis

local PurchaseService = {}

-- Co daje każdy produkt. Dostaje dane konta, zmienia je na miejscu.
local GRANTS: { [number]: (any) -> () } = {
	[Products.ExtraSlot] = function(account)
		-- shortcut: przy 6 slotach zakup przepada (klient blokuje przycisk); zwrot Robux tylko ręcznie przez support.
		if account.slotsUnlocked < AccountConfig.MAX_SLOTS then
			account.slotsUnlocked += 1
		end
	end,
}

-- Paczki spinów wariantu: +spins do konta.
for _, pack in Products.SpinPacks do
	GRANTS[pack.id] = function(account)
		account.variantSpins += pack.spins
	end
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if player == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox ponowi przy następnym wejściu gracza
	end
	local profile = PlayerDataService.waitForProfile(player)
	if profile == nil then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local purchaseId = tostring(receipt.PurchaseId)
	local grant = GRANTS[receipt.ProductId]
	if receipt.ProductId == 0 or grant == nil then
		warn(`[PurchaseService] unknown product {receipt.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- shortcut: processedReceipts rośnie bez końca; przy tysiącach zakupów trzymać tylko ostatnie N.
	if not profile.Data.processedReceipts[purchaseId] then
		grant(profile.Data)
		profile.Data.processedReceipts[purchaseId] = true
	end

	-- Potwierdzamy dopiero, gdy zakup jest zapisany w DataStore (inaczej crash serwera = utracony zakup).
	local deadline = os.clock() + SAVE_TIMEOUT
	profile:Save()
	while profile:IsActive() and os.clock() < deadline do
		if profile.LastSavedData.processedReceipts[purchaseId] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		task.wait(0.5)
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Spiny to płatne losowanie: przed otwarciem zakupu serwer sprawdza PolicyService (wymóg Robloxa).
-- Okno zakupu otwiera serwer, więc gracz z ograniczeniem nie dostanie go z naszego UI.
-- shortcut: zakup otwarty mimo to z klienta (exploit) zostanie przyznany — gracz zapłacił, więc nie odbieramy.
local function onBuySpins(player: Player, packIndex: unknown)
	if not RateLimit.allow(player, "Buy", 1, 3) then
		return { ok = false, message = Strings.Errors.TooFast }
	end
	if typeof(packIndex) ~= "number" or packIndex % 1 ~= 0 or packIndex < 1 or packIndex > #Products.SpinPacks then
		return { ok = false, message = Strings.Errors.InvalidChoice }
	end
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok or policy.ArePaidRandomItemsRestricted then
		return { ok = false, message = Strings.Errors.SpinsUnavailable }
	end
	MarketplaceService:PromptProductPurchase(player, Products.SpinPacks[packIndex].id)
	return { ok = true }
end

function PurchaseService.init()
	MarketplaceService.ProcessReceipt = processReceipt :: any
	Remotes.getFunction(Remotes.Names.BuySpins).OnServerInvoke = onBuySpins :: any
end

return PurchaseService
