-- PABLOX HUB • LOADER AES-256-GCM (v2: arquivo pré-criptografado + módulos)
-- Baixa o Hub criptografado do Worker (/api/public/load-hub), descriptografa na memória, executa e descarta o texto claro.
-- Também expõe getgenv().PABLOX_MODULE para o Hub baixar módulos criptografados (aba DONO) só quando precisar.
local PBX = (function()
-- PBX1: AES-256-GCM (Luau puro). Formato: "PBX1." .. base64(iv[12] .. cifrado .. tag[16]), AAD = "PBX1"
local bit = bit32
local band, bxor, rshift, lshift = bit.band, bit.bxor, bit.rshift, bit.lshift
local unpack = table.unpack or unpack
local M = {}

-- ---------- tabelas AES (geradas em tempo de execução) ----------
local Sbox, Te0, Te1, Te2, Te3 = {}, {}, {}, {}, {}
do
local function xt(a)
a = a * 2
if a >= 256 then
a = bxor(a, 0x11b)
end
return a
end
local p, q = 1, 1
repeat
-- p *= 3
p = bxor(p, xt(p))
-- q /= 3
q = bxor(q, lshift(q, 1))
q = bxor(q, lshift(q, 2))
q = bxor(q, lshift(q, 4))
q = band(q, 255)
if q >= 128 then
q = bxor(q, 0x09)
end
local x = bxor(q, bxor(((lshift(q, 1) % 256) + rshift(q, 7)), bxor(((lshift(q, 2) % 256) + rshift(q, 6)), bxor(((lshift(q, 3) % 256) + rshift(q, 5)), ((lshift(q, 4) % 256) + rshift(q, 4))))))
Sbox[p] = bxor(x, 0x63)
until p == 1
Sbox[0] = 0x63
for i = 0, 255 do
local s = Sbox[i]
local s2 = xt(s)
local s3 = bxor(s2, s)
local w = bxor(lshift(s2, 24), bxor(lshift(s, 16), bxor(lshift(s, 8), s3)))
Te0[i] = w
Te1[i] = bxor(rshift(w, 8), lshift(band(w, 255), 24))
Te2[i] = bxor(rshift(w, 16), lshift(band(w, 65535), 16))
Te3[i] = bxor(rshift(w, 24), lshift(band(w, 16777215), 8))
end
end

local function ExpandKey(K) -- K: 32 bytes (tabela) -> 60 palavras
local W = {}
for i = 0, 7 do
W[i] = bxor(lshift(K[i * 4 + 1], 24), bxor(lshift(K[i * 4 + 2], 16), bxor(lshift(K[i * 4 + 3], 8), K[i * 4 + 4])))
end
local Rcon = 1
for i = 8, 59 do
local t = W[i - 1]
if i % 8 == 0 then
t = bxor(lshift(t, 8) % 4294967296, rshift(t, 24))
t = bxor(lshift(Sbox[band(rshift(t, 24), 255)], 24), bxor(lshift(Sbox[band(rshift(t, 16), 255)], 16), bxor(lshift(Sbox[band(rshift(t, 8), 255)], 8), Sbox[band(t, 255)])))
t = bxor(t, lshift(Rcon, 24))
Rcon = Rcon * 2
if Rcon >= 256 then
Rcon = bxor(Rcon, 0x11b)
end
elseif i % 8 == 4 then
t = bxor(lshift(Sbox[band(rshift(t, 24), 255)], 24), bxor(lshift(Sbox[band(rshift(t, 16), 255)], 16), bxor(lshift(Sbox[band(rshift(t, 8), 255)], 8), Sbox[band(t, 255)])))
end
W[i] = bxor(W[i - 8], t)
end
return W
end

-- cifra um bloco (4 palavras) e devolve 4 palavras
local function EncBlock(W, a0, a1, a2, a3)
local s0, s1, s2, s3 = bxor(a0, W[0]), bxor(a1, W[1]), bxor(a2, W[2]), bxor(a3, W[3])
local k = 4
for _ = 1, 13 do
local t0 = bxor(Te0[rshift(s0, 24)], bxor(Te1[band(rshift(s1, 16), 255)], bxor(Te2[band(rshift(s2, 8), 255)], bxor(Te3[band(s3, 255)], W[k]))))
local t1 = bxor(Te0[rshift(s1, 24)], bxor(Te1[band(rshift(s2, 16), 255)], bxor(Te2[band(rshift(s3, 8), 255)], bxor(Te3[band(s0, 255)], W[k + 1]))))
local t2 = bxor(Te0[rshift(s2, 24)], bxor(Te1[band(rshift(s3, 16), 255)], bxor(Te2[band(rshift(s0, 8), 255)], bxor(Te3[band(s1, 255)], W[k + 2]))))
local t3 = bxor(Te0[rshift(s3, 24)], bxor(Te1[band(rshift(s0, 16), 255)], bxor(Te2[band(rshift(s1, 8), 255)], bxor(Te3[band(s2, 255)], W[k + 3]))))
s0, s1, s2, s3 = t0, t1, t2, t3
k = k + 4
end
local function F(x0, x1, x2, x3, rk)
return bxor(lshift(Sbox[rshift(x0, 24)], 24), bxor(lshift(Sbox[band(rshift(x1, 16), 255)], 16), bxor(lshift(Sbox[band(rshift(x2, 8), 255)], 8), bxor(Sbox[band(x3, 255)], rk))))
end
return F(s0, s1, s2, s3, W[k]), F(s1, s2, s3, s0, W[k + 1]), F(s2, s3, s0, s1, W[k + 2]), F(s3, s0, s1, s2, W[k + 3])
end

-- ---------- GHASH (tabela de 4 bits) ----------
local LAST4 = {[0]=0x0000, 0x1c20, 0x3840, 0x2460, 0x7080, 0x6ca0, 0x48c0, 0x54e0, 0xe100, 0xfd20, 0xd940, 0xc560, 0x9180, 0x8da0, 0xa9c0, 0xb5e0}
local function MakeGhash(H0, H1, H2, H3)
local T0, T1, T2, T3 = {[0] = 0}, {[0] = 0}, {[0] = 0}, {[0] = 0}
local v0, v1, v2, v3 = H0, H1, H2, H3
T0[8], T1[8], T2[8], T3[8] = v0, v1, v2, v3
local i = 4
while i >= 1 do
local lsb = band(v3, 1)
v3 = bxor(rshift(v3, 1), lshift(band(v2, 1), 31))
v2 = bxor(rshift(v2, 1), lshift(band(v1, 1), 31))
v1 = bxor(rshift(v1, 1), lshift(band(v0, 1), 31))
v0 = rshift(v0, 1)
if lsb == 1 then
v0 = bxor(v0, 0xE1000000)
end
T0[i], T1[i], T2[i], T3[i] = v0, v1, v2, v3
i = i // 2
end
local a = 2
while a <= 8 do
for j = 1, a - 1 do
T0[a + j], T1[a + j], T2[a + j], T3[a + j] = bxor(T0[a], T0[j]), bxor(T1[a], T1[j]), bxor(T2[a], T2[j]), bxor(T3[a], T3[j])
end
a = a * 2
end
-- multiplica (y0..y3 ^ bloco) por H
return function(x0, x1, x2, x3)
local xs = {x0, x1, x2, x3}
local z0, z1, z2, z3 = 0, 0, 0, 0
local first = true
for wi = 4, 1, -1 do
local w = xs[wi]
for sh = 0, 24, 8 do
local byte = band(rshift(w, sh), 255)
local lo, hi = band(byte, 15), rshift(byte, 4)
if not first then
local rem = band(z3, 15)
z3 = bxor(rshift(z3, 4), lshift(band(z2, 15), 28))
z2 = bxor(rshift(z2, 4), lshift(band(z1, 15), 28))
z1 = bxor(rshift(z1, 4), lshift(band(z0, 15), 28))
z0 = bxor(rshift(z0, 4), lshift(LAST4[rem], 16))
z0, z1, z2, z3 = bxor(z0, T0[lo]), bxor(z1, T1[lo]), bxor(z2, T2[lo]), bxor(z3, T3[lo])
else
z0, z1, z2, z3 = T0[lo], T1[lo], T2[lo], T3[lo]
first = false
end
local rem = band(z3, 15)
z3 = bxor(rshift(z3, 4), lshift(band(z2, 15), 28))
z2 = bxor(rshift(z2, 4), lshift(band(z1, 15), 28))
z1 = bxor(rshift(z1, 4), lshift(band(z0, 15), 28))
z0 = bxor(rshift(z0, 4), lshift(LAST4[rem], 16))
z0, z1, z2, z3 = bxor(z0, T0[hi]), bxor(z1, T1[hi]), bxor(z2, T2[hi]), bxor(z3, T3[hi])
end
end
return z0, z1, z2, z3
end
end

-- ---------- SHA-256 (só para a chave em texto) ----------
local K256 = {
0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2}
local function Sha256(Text)
local function ror(x, n)
return bxor(rshift(x, n), lshift(x, 32 - n) % 4294967296)
end
local H = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
local Len = #Text
local Msg = Text .. "\128" .. string.rep("\0", (55 - Len) % 64)
local Bits = Len * 8
Msg = Msg .. string.char(0, 0, 0, 0, band(rshift(Bits, 24), 255), band(rshift(Bits, 16), 255), band(rshift(Bits, 8), 255), band(Bits, 255))
for Off = 1, #Msg, 64 do
local W = {}
for i = 0, 15 do
local a, b, c, d = string.byte(Msg, Off + i * 4, Off + i * 4 + 3)
W[i] = bxor(lshift(a, 24), bxor(lshift(b, 16), bxor(lshift(c, 8), d)))
end
for i = 16, 63 do
local w15, w2 = W[i - 15], W[i - 2]
local s0 = bxor(ror(w15, 7), bxor(ror(w15, 18), rshift(w15, 3)))
local s1 = bxor(ror(w2, 17), bxor(ror(w2, 19), rshift(w2, 10)))
W[i] = (W[i - 16] + s0 + W[i - 7] + s1) % 4294967296
end
local a, b, c, d, e, f, g, h = H[1], H[2], H[3], H[4], H[5], H[6], H[7], H[8]
for i = 0, 63 do
local S1 = bxor(ror(e, 6), bxor(ror(e, 11), ror(e, 25)))
local ch = bxor(band(e, f), band(bxor(e, 4294967295), g))
local t1 = (h + S1 + ch + K256[i + 1] + W[i]) % 4294967296
local S0 = bxor(ror(a, 2), bxor(ror(a, 13), ror(a, 22)))
local maj = bxor(band(a, b), bxor(band(a, c), band(b, c)))
local t2 = (S0 + maj) % 4294967296
h, g, f, e, d, c, b, a = g, f, e, (d + t1) % 4294967296, c, b, a, (t1 + t2) % 4294967296
end
H[1], H[2], H[3], H[4] = (H[1] + a) % 4294967296, (H[2] + b) % 4294967296, (H[3] + c) % 4294967296, (H[4] + d) % 4294967296
H[5], H[6], H[7], H[8] = (H[5] + e) % 4294967296, (H[6] + f) % 4294967296, (H[7] + g) % 4294967296, (H[8] + h) % 4294967296
end
local Out = {}
for i = 1, 8 do
local v = H[i]
Out[#Out + 1] = string.char(band(rshift(v, 24), 255), band(rshift(v, 16), 255), band(rshift(v, 8), 255), band(v, 255))
end
return table.concat(Out)
end

-- ---------- base64 ----------
local B64 = {}
do
local Alpha = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
for i = 1, 64 do
B64[string.byte(Alpha, i)] = i - 1
end
B64[string.byte("-")] = 62
B64[string.byte("_")] = 63
end
local function B64Decode(Text)
local Out, n = {}, 0
local acc, bits = 0, 0
for i = 1, #Text do
local v = B64[string.byte(Text, i)]
if v then
acc = acc * 64 + v
bits = bits + 6
if bits >= 8 then
bits = bits - 8
local p = 2 ^ bits
n = n + 1
Out[n] = math.floor(acc / p)
acc = acc % p
end
end
end
return Out, n
end

-- chave: 64 hex = bytes direto • 44 chars base64 (32 bytes) = bytes direto • qualquer outro texto = SHA-256(texto)
local function DeriveKey(Secret)
Secret = tostring(Secret or "")
local K = {}
if #Secret == 64 and not string.find(Secret, "[^0-9a-fA-F]") then
for i = 1, 64, 2 do
K[#K + 1] = tonumber(string.sub(Secret, i, i + 1), 16)
end
return K
end
if #Secret == 44 and string.sub(Secret, -1) == "=" and not string.find(string.sub(Secret, 1, 43), "[^A-Za-z0-9%+/]") then
local Bytes, n = B64Decode(Secret)
if n == 32 then
return Bytes
end
end
local Raw = Sha256(Secret)
for i = 1, 32 do
K[i] = string.byte(Raw, i)
end
return K
end

local function ToString(Bytes, n)
local Parts = {}
local i = 1
while i <= n do
local j = math.min(i + 4095, n)
Parts[#Parts + 1] = string.char(unpack(Bytes, i, j))
i = j + 1
end
return table.concat(Parts)
end

function M.Decrypt(Blob, Secret)
if type(Blob) ~= "string" or string.sub(Blob, 1, 5) ~= "PBX1." then
error("conteúdo não está no formato PBX1")
end
local Data, n = B64Decode(string.sub(Blob, 6))
if n < 12 + 16 then
error("conteúdo criptografado inválido")
end
local W = ExpandKey(DeriveKey(Secret))
local Len = n - 28
local function Word(o)
return bxor(lshift(Data[o], 24), bxor(lshift(Data[o + 1], 16), bxor(lshift(Data[o + 2], 8), Data[o + 3])))
end
local iv0, iv1, iv2 = Word(1), Word(5), Word(9)
local h0, h1, h2, h3 = EncBlock(W, 0, 0, 0, 0)
local Mul = MakeGhash(h0, h1, h2, h3)
-- GHASH: AAD ("PBX1"), texto cifrado, comprimentos
local y0, y1, y2, y3 = Mul(0x50425831, 0, 0, 0)
local Full = Len // 16
local base = 12
for b = 0, Full - 1 do
local o = base + b * 16 + 1
y0, y1, y2, y3 = Mul(bxor(y0, Word(o)), bxor(y1, Word(o + 4)), bxor(y2, Word(o + 8)), bxor(y3, Word(o + 12)))
end
local Rest = Len - Full * 16
if Rest > 0 then
local o = base + Full * 16
local T = {0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0}
for i = 1, Rest do
T[i] = Data[o + i]
end
local function TW(k)
return bxor(lshift(T[k], 24), bxor(lshift(T[k + 1], 16), bxor(lshift(T[k + 2], 8), T[k + 3])))
end
y0, y1, y2, y3 = Mul(bxor(y0, TW(1)), bxor(y1, TW(5)), bxor(y2, TW(9)), bxor(y3, TW(13)))
end
local CtBits = Len * 8
y0, y1, y2, y3 = Mul(bxor(y0, 0), bxor(y1, 32), bxor(y2, math.floor(CtBits / 4294967296)), bxor(y3, CtBits % 4294967296))
local e0, e1, e2, e3 = EncBlock(W, iv0, iv1, iv2, 1)
local t0, t1, t2, t3 = bxor(y0, e0), bxor(y1, e1), bxor(y2, e2), bxor(y3, e3)
local tg = base + Len
local ok = t0 == Word(tg + 1) and t1 == Word(tg + 5) and t2 == Word(tg + 9) and t3 == Word(tg + 13)
if not ok then
error("HUB_AES_KEY incorreta ou conteúdo adulterado (tag GCM inválida)")
end
-- CTR
local Out = {}
local ctr = 2
local pos = 0
while pos < Len do
local k0, k1, k2, k3 = EncBlock(W, iv0, iv1, iv2, ctr)
local ks = {rshift(k0, 24), band(rshift(k0, 16), 255), band(rshift(k0, 8), 255), band(k0, 255), rshift(k1, 24), band(rshift(k1, 16), 255), band(rshift(k1, 8), 255), band(k1, 255), rshift(k2, 24), band(rshift(k2, 16), 255), band(rshift(k2, 8), 255), band(k2, 255), rshift(k3, 24), band(rshift(k3, 16), 255), band(rshift(k3, 8), 255), band(k3, 255)}
local m = math.min(16, Len - pos)
for i = 1, m do
Out[pos + i] = bxor(Data[base + pos + i], ks[i])
end
pos = pos + m
ctr = ctr + 1
end
Data = nil
local Plain = ToString(Out, Len)
Out = nil
return Plain
end
M.Sha256 = Sha256
return M

end)()

-- ================== CONFIGURAÇÃO ==================
local WORKER_URL = "https://SEU-SITE.com"            -- endereço do seu Worker
local HUB_KEY = ""                                    -- sua Key do Hub (ou use PABLOX_KEY.txt / getgenv().PABLOX_KEY)
local HUB_AES_KEY = "COLE_AQUI_A_HUB_AES_KEY"         -- a MESMA HUB_AES_KEY configurada no Worker
local HUB_SCRIPT = ""                                 -- "" = Hub normal • "lite" • "love" • "dono"
-- ===================================================

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local Player = Players.LocalPlayer
local Env = (typeof(getgenv) == "function" and getgenv()) or _G

local function Cfg(Name, Fallback)
local V = Env[Name]
if typeof(V) == "string" and V ~= "" then
return V
end
return Fallback
end
local Url = string.gsub(Cfg("PABLOX_WORKER_URL", WORKER_URL), "/+%s*$", "")
local Key = Cfg("PABLOX_KEY", HUB_KEY)
local AesKey = Cfg("PABLOX_AES_KEY", HUB_AES_KEY)
local Kind = Cfg("PABLOX_SCRIPT", HUB_SCRIPT)
if Key == "" and typeof(isfile) == "function" and typeof(readfile) == "function" then
pcall(function()
if isfile("PABLOX_KEY.txt") then
Key = (string.gsub(readfile("PABLOX_KEY.txt"), "%s+", ""))
end
end)
end
if Key == "" then
return warn("PABLOX HUB: informe sua Key (HUB_KEY no loader ou getgenv().PABLOX_KEY).")
end
if AesKey == "" or AesKey == "COLE_AQUI_A_HUB_AES_KEY" then
return warn("PABLOX HUB: informe a HUB_AES_KEY no loader.")
end

-- o Hub usa isto no "atualizar sem executar de novo" (a chave não fica em texto dentro do Hub)
Env.PABLOX_DECRYPT = function(Blob)
return PBX.Decrypt(Blob, AesKey)
end
-- o Hub recebe o endereço e a Key por aqui (o arquivo criptografado no R2 não é alterado pelo Worker)
Env.PABLOX_WORKER_URL = Url
Env.PABLOX_KEY = Key

local Req = (typeof(request) == "function" and request) or (typeof(http_request) == "function" and http_request) or (typeof(syn) == "table" and syn.request) or nil
if not Req then
return warn("PABLOX HUB: este executor não tem request/http_request.")
end

-- pede ao Worker (Key validada lá). Extra = {module = "owner"} para módulos. Devolve o texto criptografado ou nil, motivo
local function Fetch(Extra)
local Payload = {userId = tostring(Player.UserId), username = Player.Name, displayName = Player.DisplayName, key = Key}
if Kind ~= "" then
Payload.script = Kind
end
for K, V in pairs(Extra or {}) do
Payload[K] = V
end
local Ok, Res = pcall(Req, {
Url = Url .. "/api/public/load-hub",
Method = "POST",
Headers = {["Content-Type"] = "application/json"},
Body = HttpService:JSONEncode(Payload),
})
if not Ok or typeof(Res) ~= "table" then
return nil, "falha ao falar com o Worker: " .. tostring(Res)
end
local Code = Res.StatusCode or Res.Status
local Body = Res.Body
if Code ~= 200 or typeof(Body) ~= "string" then
local Msg = typeof(Body) == "string" and Body or ""
pcall(function()
local J = HttpService:JSONDecode(Body)
Msg = tostring(J.error or J.message or Msg)
end)
return nil, "o Worker recusou (" .. tostring(Code) .. "): " .. Msg
end
return Body
end

-- módulos: cada pedaço do Hub (ex.: a aba DONO) chega criptografado, é aberto só na hora de usar e o texto claro é descartado
Env.PABLOX_MODULE = function(Name, Ctx)
local Body, Why = Fetch({module = Name})
if not Body then
error(Why, 0)
end
local Plain = PBX.Decrypt(Body, AesKey)
Body = nil
local Fn, Err = loadstring(Plain)
Plain = nil
if not Fn then
error("o módulo " .. tostring(Name) .. " não compilou: " .. tostring(Err), 0)
end
local Result = Fn(Ctx)
Fn = nil
pcall(collectgarbage)
return Result
end

local Body, Why = Fetch()
if not Body then
return warn("PABLOX HUB: " .. tostring(Why))
end

-- 1) descriptografa só agora, na memória
local DecOk, Plain = pcall(PBX.Decrypt, Body, AesKey)
Body = nil
if not DecOk then
return warn("PABLOX HUB: " .. tostring(Plain))
end
-- 2) compila e descarta o texto claro imediatamente
local Fn, Err = loadstring(Plain)
Plain = nil
pcall(collectgarbage)
if not Fn then
return warn("PABLOX HUB: o Hub não compilou: " .. tostring(Err))
end
-- 3) roda
local RunOk, RunErr = pcall(Fn)
Fn = nil
pcall(collectgarbage)
if not RunOk then
warn("PABLOX HUB: erro ao iniciar: " .. tostring(RunErr))
end
