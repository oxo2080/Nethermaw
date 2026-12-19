// Dopisuje wynik upload_image (JSON z stdin: url → rbxassetid) do v2_asset_ids.json (nazwa pliku → id).
const fs = require("fs");
const file = __dirname + "/v2_asset_ids.json";
const ids = JSON.parse(fs.readFileSync(file, "utf8"));
const add = JSON.parse(fs.readFileSync(0, "utf8"));
for (const [url, v] of Object.entries(add)) ids[url.split("/").pop().replace(".png", "")] = v.replace("rbxassetid://", "");
fs.writeFileSync(file, JSON.stringify(ids, null, 1));
console.log("merged", Object.keys(add).length);
