return function(s)
  return "'" .. tostring(s or ""):gsub("'", "'\\''") .. "'"
end
