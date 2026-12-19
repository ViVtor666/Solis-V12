-- Run from COPY/ with desktop Lua 5.3 or 5.4: lua ../AfterGlow/TESTS/run.lua
-- Every case supplies its own EdgeTX API mocks. Keep them local to that
-- case, including in scripts loaded by the widget. sticks.lua is input data.
local cases = {
  "public", "bindings", "layout", "meter", "angle", "physics", "profiles",
  "descent", "circuit", "flights", "impact", "flip", "recovery", "timing",
  "motor", "lights", "reset101", "tune102", "stress"
}
for _,name in ipairs(cases) do
  print("\n-- " .. name)
  local env=setmetatable({}, {__index=_G})
  env._G=env
  env.loadfile=function(path,mode)
    return loadfile(path,mode,env)
  end
  env.dofile=function(path)
    return assert(env.loadfile(path))()
  end
  env.dofile("../AfterGlow/TESTS/" .. name .. ".lua")
end
print(("\nAfterGlow passed %d test scripts."):format(#cases))
