-- Extended and the original drive the same contracts, map icons and payments.
-- Say whether the original is switched on, so only one of them ever plays.
-- The same check finds any other script by its name.
return function(vise,name)
    name=name or "InPerpetuity"
    local ok,found=pcall(function()
        for _,script in ipairs(vise.perf.stats().scripts) do
            -- VISE may list a bare name, a file name or a path.
            if script.name:gsub("%.luau$",""):match("[^/\\]+$")==name then return true end
        end
        return false
    end)
    return ok and found
end
