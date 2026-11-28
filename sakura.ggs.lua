do
    local VALID_KEYS = {
        ['sakura-4080-vip']   = true,
        ['sakura-4080-pro']   = true,
        ['sakura-4080-max']   = true,
        ['sakura-4080-lite']  = true,
        ['sakura-4080-ultra'] = true,
        ['sakura-4080-alpha'] = true,
        ['sakura-4080-beta']  = true,
        ['sakura-4080-omega'] = true,
        ['sakura-4080-nova']  = true,
        ['sakura-4080-prime'] = true,
    }

    local KEY_FILE_ROOT    = 'sakura_saved_key.txt'
    local KEY_FILE_INSTALL = 'pistonware/sakura_key.txt'

    local function trimKey(s)
        if type(s) ~= 'string' then return nil end
        s = s:gsub('%c', '')
        s = s:gsub('^%s+', ''):gsub('%s+$', '')
        if s == '' then return nil end
        return s
    end

    local function tryWrite(path, content)
        if type(writefile) ~= 'function' then return false, 'no writefile' end
        local ok, err = pcall(writefile, path, content)
        if not ok then return false, 'write error: '..tostring(err) end
        if type(readfile) ~= 'function' then return true end
        local rok, back = pcall(readfile, path)
        if not rok or type(back) ~= 'string' then return false, 'readback failed' end
        if trimKey(back) ~= content then
            return false, 'readback mismatch: got "'..tostring(back)..'"'
        end
        return true
    end

    local function tryRead(path)
        if type(readfile) ~= 'function' then return nil end
        if type(isfile) == 'function' then
            local fok, fexists = pcall(isfile, path)
            if fok and not fexists then return nil end
        end
        local ok, body = pcall(readfile, path)
        if not ok then return nil end
        return trimKey(body)
    end

    local function ensureInstallFolder()
        if type(isfolder) == 'function' and isfolder('pistonware') then return true end
        if type(makefolder) == 'function' then
            pcall(makefolder, 'pistonware')
            if type(isfolder) == 'function' and isfolder('pistonware') then return true end
        end
        return false
    end

    local function saveKey(key)
        key = trimKey(key)
        if not key then return false end
        pcall(function() getgenv().SakuraSavedKey = key end)
        pcall(function() shared.SakuraSavedKey = key end)

        local savedAny = false
        local rootOk, rootErr = tryWrite(KEY_FILE_ROOT, key)
        if rootOk then
            savedAny = true
            console:SetLine('Key saved to '..KEY_FILE_ROOT, Palette.Ok)
        else
            warn('[Sakura] root save failed: '..tostring(rootErr))
        end
        if ensureInstallFolder() then
            local instOk, instErr = tryWrite(KEY_FILE_INSTALL, key)
            if instOk then
                savedAny = true
            else
                warn('[Sakura] install save failed: '..tostring(instErr))
            end
        end
        if not savedAny then
            warn('[Sakura] no persistent save path worked; will prompt next launch')
        end
        return savedAny
    end

    local function loadSavedKey()
        local c = nil
        pcall(function() c = getgenv().SakuraSavedKey end)
        if type(c) == 'string' then
            local t = trimKey(c)
            if t and VALID_KEYS[t] then return t, 'getgenv cache' end
        end
        local s = nil
        pcall(function() s = shared.SakuraSavedKey end)
        if type(s) == 'string' then
            local t = trimKey(s)
            if t and VALID_KEYS[t] then return t, 'shared cache' end
        end
        local r = tryRead(KEY_FILE_ROOT)
        if r and VALID_KEYS[r] then return r, KEY_FILE_ROOT end
        local i = tryRead(KEY_FILE_INSTALL)
        if i and VALID_KEYS[i] then return i, KEY_FILE_INSTALL end
        return nil
    end

    local function clipboardSet(text)
        local fn = setclipboard or toclipboard or (Clipboard and Clipboard.set)
        if not fn then return false end
        return (pcall(fn, text))
    end

    local authenticated = false
    local savedKey, savedFrom = loadSavedKey()
    if savedKey then
        authenticated = true
        console:SetLine('Saved key found ('..tostring(savedFrom)..') - skipping prompt.', Palette.Ok)
        task.wait(0.6)
    end

    while not authenticated do
        local key = console:AskKey({
            message = 'Enter your key below to continue.',
            placeholder = 'Paste your key here',
            footer = 'No key? Pick a link -> finish the checkpoints -> paste the key above.',
            submitText = 'Submit',
            helpText = 'Need Help?',
            links = {
                {text = 'Work.ink (Recommended)', width = 200, onClick = function(say)
                    if clipboardSet('https://ads.luarmor.net/get_key?for=Pistonware_Workink-cjPVCqOPPBCJ') then say('Copied Work.ink link!') else say('Copy failed.', 'err') end
                end},
                {text = 'LootLabs', onClick = function(say)
                    if clipboardSet('https://ads.luarmor.net/get_key?for=Pistonware_LootLabs-xnpnovpEljPO') then say('Copied LootLabs link!') else say('Copy failed.', 'err') end
                end}
            },
            onHelp = function(say)
                if clipboardSet('https://discord.gg/pistonware') then say('Help link copied!') else say('Copy failed.', 'err') end
            end,
            onSubmit = function(keyText, say)
                local k = trimKey(keyText)
                if k and VALID_KEYS[k] then
                    authenticated = true
                    local saved = saveKey(k)
                    if saved then
                        say('Key valid - saved for next time.', 'ok')
                    else
                        say('Key valid - but save failed. Will prompt next time.', 'ok')
                    end
                    return true
                else
                    say('Invalid key. Access denied.', 'err')
                    return false
                end
            end
        })
        if console:IsAborted() or not key then
            local msg = 'Key entry cancelled.'
            console:Fail(msg)
            releaseBoot()
            return
        end
    end
end