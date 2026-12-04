-- jfm-honka-reigenv.lua —— 前言（例言）用的竖排 JFM
--
-- 以 jlreq 的竖排 JFM（jfm-jlreqv.lua）为底，只改句读点：
--   原书例言里“、”“。”不占格，挂在前一个字的右下角，后一个字紧接着排。
--   所以把这两类字的宽度（竖排时是行进方向的长度）设为 0，
--   去掉它们前后的 JFM 空白和行末调整，字形往上、往右挪到前一字的右下角。
-- 在 honka.cls 的字体一节里，用 TateFeatures={JFM=honka-reigenv} 指定。
--
-- jfm-jlreqv.lua 的最后一行调用 luatexja.jfont.define_jfm(jfm)，表是局部变量，
-- 拿不到。这里临时换掉 define_jfm，把表截下来，改完再交给原函数。

local define = luatexja.jfont.define_jfm
local jfm
luatexja.jfont.define_jfm = function(t) jfm = t end
local ok, err = pcall(dofile, kpse.find_file("jfm-jlreqv.lua", "lua"))
luatexja.jfont.define_jfm = define
if not ok then error(err) end

-- jlreqv 的字类：6 是句点（。．），7 是读点（、，）
local zero = { 6, 7 }

-- 字形的挪动量，单位是字号。竖排时 JFM 的 left 为正往行首（上）挪，down 为负往右挪（试出来的）。
-- 照片里读点的墨迹在前一字字身的右下角，略出字身右缘。
-- 右移不够的话，墨迹会压进前一字的笔画里看不见（“は、”“に、”最明显），0.25 就不够
local shift_up = 0.5
local shift_right = 0.4

for _, c in ipairs(zero) do
  local cls = jfm[c]
  cls.width = 0
  cls.glue = {}
  cls.kern = {}
  cls.end_adjust = nil
  cls.align = "left"
  cls.left = shift_up
  cls.down = -shift_right
end

-- 其他字类到句读点之间的空白也去掉
for k, cls in pairs(jfm) do
  if type(k) == "number" then
    for _, c in ipairs(zero) do
      if cls.glue then cls.glue[c] = nil end
      if cls.kern then cls.kern[c] = nil end
    end
  end
end

define(jfm)
