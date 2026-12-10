local cupid = require("cupid")

function love.load()
    screenWidth = love.graphics.getWidth()
    screenHeight = love.graphics.getHeight()

    titleFont = love.graphics.newFont(52)
    headingFont = love.graphics.newFont(26)
    uiFont = love.graphics.newFont(16)
    smallFont = love.graphics.newFont(12)

    menuMusic = love.audio.newSource("music/bounce.wav", "stream")
    menuMusic:setLooping(true)
    menuMusic:setVolume(0.5)
    menuMusic:play()

    draftMusic = love.audio.newSource("music/Game.wav", "stream")
    draftMusic:setLooping(true)
    draftMusic:setVolume(0.5)

    battleMusic = love.audio.newSource("music/Battle.wav", "stream")
    battleMusic:setLooping(true)
    battleMusic:setVolume(0.5)

    gameState = "menu"

    totalRounds = 5
    currentRound = 1
    p1Points = 0
    p2Points = 0
    roundLoser = 1
    matchWinner = 0
    statusMessage = ""
    canReroll = true
    rallyCombo = 0
    blinkTimer = 0
    countdownTimer = 3

    shakeTimer = 0
    shakeIntensity = 0
    particles = {}
    ballTrail = {}

    p1Stats = { h = 130, speed = 400, maxLives = 1, power = 1.05, shield = false, hazardBonus = 0, superpower = "smash" }
    p2Stats = { h = 130, speed = 400, maxLives = 1, power = 1.05, shield = false, hazardBonus = 0, superpower = "smash" }
    ballRadius = 10
    baseBallSpeed = 320
    arenaTop = 68
    arenaBottom = screenHeight - 36
    bumper = nil
    bumperDir = 1
    bumperSpeed = 0
    gravityPull = 0
    chaosSpin = false

    pickingPlayer = 1
    superpowerBtns = {
        { x = screenWidth / 2 - 310, y = screenHeight / 2 - 20, w = 195, h = 95, id = "smash",  title = "POWER SMASH",  desc = "Next hit blasts ball\nat 1.85x speed" },
        { x = screenWidth / 2 - 97,  y = screenHeight / 2 - 20, w = 195, h = 95, id = "freeze", title = "TIME FREEZE",  desc = "Stops the ball in\nmid-air for 1.2s" },
        { x = screenWidth / 2 + 115, y = screenHeight / 2 - 20, w = 195, h = 95, id = "clone",  title = "SHADOW CLONE", desc = "Spawns a decoy\npaddle for 3.5s" }
    }

    startBtn = { x = screenWidth / 2 - 120, y = screenHeight / 2 + 45, w = 240, h = 54, text = "PLAY MATCH" }

    roundBtns = {
        { x = screenWidth / 2 - 205, y = screenHeight / 2 + 10, w = 125, h = 52, rounds = 5,  text = "5 ROUNDS" },
        { x = screenWidth / 2 - 62,  y = screenHeight / 2 + 10, w = 125, h = 52, rounds = 10, text = "10 ROUNDS" },
        { x = screenWidth / 2 + 80,  y = screenHeight / 2 + 10, w = 125, h = 52, rounds = 15, text = "15 ROUNDS" }
    }

    rerollBtn = { x = screenWidth / 2 - 95, y = screenHeight / 2 + 105, w = 190, h = 42, text = "REROLL CARDS (1X)" }

    allModifiers = {
        { type = "adv", id = "longer_paddle", title = "ADVANTAGE:\nGiant Paddle",    desc = "Increases your paddle\nsize for the match" },
        { type = "adv", id = "faster_speed",  title = "ADVANTAGE:\nHyper Thrusters", desc = "Boosts your paddle\nmovement speed" },
        { type = "adv", id = "extra_life",    title = "ADVANTAGE:\n+1 Extra Life",   desc = "Start future rounds\nwith +1 extra life" },
        { type = "adv", id = "power_shot",    title = "ADVANTAGE:\nPlasma Smash",    desc = "Your normal hits return\nthe ball faster" },
        { type = "adv", id = "goal_shield",   title = "ADVANTAGE:\nGoal Barrier",    desc = "Blocks 1 goal behind\nyou each round" },
        { type = "adv", id = "shrink_rival",  title = "ADVANTAGE:\nShrink Rival",    desc = "Makes your opponent's\npaddle smaller" },

        { type = "haz", id = "bigger_arena",  title = "HAZARD:\nWide Arena",         desc = "Expands court walls\n(+1 Win Point Bonus)" },
        { type = "haz", id = "smaller_ball",  title = "HAZARD:\nMicro Ball",         desc = "Shrinks the ball size\n(+1 Win Point Bonus)" },
        { type = "haz", id = "center_bumper", title = "HAZARD:\nMoving Bumper",      desc = "Adds sliding obstacle\n(+1 Win Point Bonus)" },
        { type = "haz", id = "turbo_ball",    title = "HAZARD:\nOverdrive Ball",     desc = "Faster base ball speed\n(+1 Win Point Bonus)" },
        { type = "haz", id = "heavy_gravity", title = "HAZARD:\nGravity Well",       desc = "Pulls ball downward\n(+1 Win Point Bonus)" },
        { type = "haz", id = "chaos_bounce",  title = "HAZARD:\nChaos Angles",       desc = "Random paddle angles\n(+1 Win Point Bonus)" }
    }

    activeModifierBtns = {}
    resetRound()
end

function triggerShake(duration, intensity)
    shakeTimer = math.max(shakeTimer, duration)
    shakeIntensity = math.max(shakeIntensity, intensity)
end

function spawnParticles(x, y, r, g, b, count)
    for i = 1, count do
        local angle = love.math.random() * math.pi * 2
        local speed = love.math.random(80, 280)
        table.insert(particles, {
            x = x,
            y = y,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            life = love.math.random(25, 50) / 100,
            maxLife = 0.5,
            size = love.math.random(3, 6),
            r = r, g = g, b = b
        })
    end
end

function pickRandomModifiers()
    local pool = {}
    for i, mod in ipairs(allModifiers) do
        pool[i] = mod
    end

    for i = #pool, 2, -1 do
        local j = love.math.random(i)
        pool[i], pool[j] = pool[j], pool[i]
    end

    activeModifierBtns = {}
    local btnW, btnH, gap = 205, 98, 18
    local totalW = (btnW * 3) + (gap * 2)
    local startX = (screenWidth - totalW) / 2

    for i = 1, 3 do
        local mod = pool[i]
        table.insert(activeModifierBtns, {
            x = startX + (i - 1) * (btnW + gap),
            y = screenHeight / 2 - 12,
            w = btnW,
            h = btnH,
            type = mod.type,
            id = mod.id,
            title = mod.title,
            desc = mod.desc
        })
    end
end

function prepareMatch(rounds)
    totalRounds = rounds
    currentRound = 1
    p1Points = 0
    p2Points = 0
    matchWinner = 0

    p1Stats = { h = 130, speed = 400, maxLives = 1, power = 1.05, shield = false, hazardBonus = 0, superpower = "smash" }
    p2Stats = { h = 130, speed = 400, maxLives = 1, power = 1.05, shield = false, hazardBonus = 0, superpower = "smash" }
    ballRadius = 10
    baseBallSpeed = 320
    arenaTop = 68
    arenaBottom = screenHeight - 36
    bumper = nil
    bumperSpeed = 0
    gravityPull = 0
    chaosSpin = false

    pickingPlayer = 1
    gameState = "select_superpower"
end

function beginPlayWithCountdown()
    resetRound()
    countdownTimer = 3.0
    gameState = "countdown"
end

function resetRound()
    local arenaCenter = (arenaTop + arenaBottom) / 2
    particles = {}
    ballTrail = {}
    rallyCombo = 0

    p1 = {
        x = 35, y = arenaCenter - p1Stats.h / 2, w = 15, h = p1Stats.h,
        speed = p1Stats.speed, lives = p1Stats.maxLives, power = p1Stats.power,
        shieldActive = p1Stats.shield,
        superpower = p1Stats.superpower, cooldown = 0,
        smashPrimed = false, cloneTimer = 0, cloneY = arenaCenter
    }
    p2 = {
        x = screenWidth - 50, y = arenaCenter - p2Stats.h / 2, w = 15, h = p2Stats.h,
        speed = p2Stats.speed, lives = p2Stats.maxLives, power = p2Stats.power,
        shieldActive = p2Stats.shield,
        superpower = p2Stats.superpower, cooldown = 0,
        smashPrimed = false, cloneTimer = 0, cloneY = arenaCenter
    }

    resetBall(love.math.random(0, 1) == 0 and 1 or -1)
end

function resetBall(direction)
    ballTrail = {}
    rallyCombo = 0
    ball = {
        x = screenWidth / 2 + (bumper and 45 * direction or 0),
        y = (arenaTop + arenaBottom) / 2,
        r = ballRadius,
        vx = baseBallSpeed * direction,
        vy = love.math.random(-220, 220),
        color = { 1, 0.4, 0.75 },
        freezeTimer = 0
    }
end

function activateSuperpower(player, isP1)
    if player.cooldown > 0 then return end
    player.cooldown = 10.0

    local r, g, b = isP1 and 0.3 or 1, isP1 and 0.75 or 0.35, isP1 and 1 or 0.35

    if player.superpower == "smash" then
        player.smashPrimed = true
        spawnParticles(player.x + player.w / 2, player.y + player.h / 2, r, g, b, 18)
    elseif player.superpower == "freeze" then
        ball.freezeTimer = 1.2
        triggerShake(0.15, 4)
        spawnParticles(ball.x, ball.y, 0.4, 0.95, 1, 22)
    elseif player.superpower == "clone" then
        player.cloneTimer = 3.5
        local arenaCenter = (arenaTop + arenaBottom) / 2
        player.cloneY = (player.y < arenaCenter) and (arenaBottom - player.h - 10) or (arenaTop + 10)
        spawnParticles(player.x + player.w / 2, player.cloneY + player.h / 2, r, g, b, 18)
    end
end

function love.update(dt)
    blinkTimer = blinkTimer + dt

    if shakeTimer > 0 then
        shakeTimer = math.max(0, shakeTimer - dt)
    end

    for i = #particles, 1, -1 do
        local p = particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(particles, i)
        end
    end

    if gameState == "countdown" then
        if love.keyboard.isDown("w") then p1.y = p1.y - p1.speed * dt end
        if love.keyboard.isDown("s") then p1.y = p1.y + p1.speed * dt end
        if love.keyboard.isDown("up") then p2.y = p2.y - p2.speed * dt end
        if love.keyboard.isDown("down") then p2.y = p2.y + p2.speed * dt end
        p1.y = math.max(arenaTop, math.min(arenaBottom - p1.h, p1.y))
        p2.y = math.max(arenaTop, math.min(arenaBottom - p2.h, p2.y))

        countdownTimer = countdownTimer - dt
        if countdownTimer <= 0 then
            gameState = "playing"
        end
        return
    end

    if gameState ~= "playing" then return end

    if p1.cooldown > 0 then p1.cooldown = math.max(0, p1.cooldown - dt) end
    if p2.cooldown > 0 then p2.cooldown = math.max(0, p2.cooldown - dt) end
    if p1.cloneTimer > 0 then p1.cloneTimer = math.max(0, p1.cloneTimer - dt) end
    if p2.cloneTimer > 0 then p2.cloneTimer = math.max(0, p2.cloneTimer - dt) end

    if love.keyboard.isDown("w") then p1.y = p1.y - p1.speed * dt end
    if love.keyboard.isDown("s") then p1.y = p1.y + p1.speed * dt end
    if love.keyboard.isDown("up") then p2.y = p2.y - p2.speed * dt end
    if love.keyboard.isDown("down") then p2.y = p2.y + p2.speed * dt end

    p1.y = math.max(arenaTop, math.min(arenaBottom - p1.h, p1.y))
    p2.y = math.max(arenaTop, math.min(arenaBottom - p2.h, p2.y))

    if bumper and bumperSpeed > 0 then
        bumper.y = bumper.y + bumperDir * bumperSpeed * dt
        if bumper.y < arenaTop + 10 then
            bumper.y = arenaTop + 10
            bumperDir = 1
        elseif bumper.y + bumper.h > arenaBottom - 10 then
            bumper.y = arenaBottom - 10 - bumper.h
            bumperDir = -1
        end
    end

    if ball.freezeTimer > 0 then
        ball.freezeTimer = math.max(0, ball.freezeTimer - dt)
        return
    end

    table.insert(ballTrail, 1, { x = ball.x, y = ball.y, r = ball.r, color = ball.color })
    if #ballTrail > 14 then
        table.remove(ballTrail)
    end

    if gravityPull > 0 then
        ball.vy = ball.vy + gravityPull * dt
    end

    ball.x = ball.x + ball.vx * dt
    ball.y = ball.y + ball.vy * dt

    if ball.y - ball.r < arenaTop then
        ball.y = arenaTop + ball.r
        ball.vy = -ball.vy
        spawnParticles(ball.x, ball.y, ball.color[1], ball.color[2], ball.color[3], 6)
    elseif ball.y + ball.r > arenaBottom then
        ball.y = arenaBottom - ball.r
        ball.vy = -ball.vy
        spawnParticles(ball.x, ball.y, ball.color[1], ball.color[2], ball.color[3], 6)
    end

    if bumper and cupid.rectsOverlap(ball.x - ball.r, ball.y - ball.r, ball.r * 2, ball.r * 2, bumper.x, bumper.y, bumper.w, bumper.h) then
        ball.vx = -ball.vx
        ball.vy = ball.vy + love.math.random(-150, 150)
        ball.x = ball.x + (ball.vx > 0 and 6 or -6)
        triggerShake(0.12, 4)
        spawnParticles(ball.x, ball.y, 0.95, 0.65, 0.2, 14)
    end

    local hitP1 = cupid.rectsOverlap(ball.x - ball.r, ball.y - ball.r, ball.r * 2, ball.r * 2, p1.x, p1.y, p1.w, p1.h)
    local hitP1Clone = (p1.cloneTimer > 0) and cupid.rectsOverlap(ball.x - ball.r, ball.y - ball.r, ball.r * 2, ball.r * 2, p1.x, p1.cloneY, p1.w, p1.h)
    if hitP1 or hitP1Clone then
        ball.x = p1.x + p1.w + ball.r
        local mult = p1.smashPrimed and 1.85 or p1.power
        if p1.smashPrimed then
            p1.smashPrimed = false
            triggerShake(0.22, 8)
            spawnParticles(ball.x, ball.y, 0.4, 0.9, 1, 28)
        else
            triggerShake(0.1, 3.5)
            spawnParticles(ball.x, ball.y, 0.3, 0.7, 1, 15)
        end
        ball.vx = math.abs(ball.vx) * mult
        if chaosSpin then ball.vy = ball.vy + love.math.random(-180, 180) end
        ball.color = { 0.3, 0.7, 1 }
        rallyCombo = rallyCombo + 1
    end

    local hitP2 = cupid.rectsOverlap(ball.x - ball.r, ball.y - ball.r, ball.r * 2, ball.r * 2, p2.x, p2.y, p2.w, p2.h)
    local hitP2Clone = (p2.cloneTimer > 0) and cupid.rectsOverlap(ball.x - ball.r, ball.y - ball.r, ball.r * 2, ball.r * 2, p2.x, p2.cloneY, p2.w, p2.h)
    if hitP2 or hitP2Clone then
        ball.x = p2.x - ball.r
        local mult = p2.smashPrimed and 1.85 or p2.power
        if p2.smashPrimed then
            p2.smashPrimed = false
            triggerShake(0.22, 8)
            spawnParticles(ball.x, ball.y, 1, 0.5, 0.2, 28)
        else
            triggerShake(0.1, 3.5)
            spawnParticles(ball.x, ball.y, 1, 0.35, 0.35, 15)
        end
        ball.vx = -math.abs(ball.vx) * mult
        if chaosSpin then ball.vy = ball.vy + love.math.random(-180, 180) end
        ball.color = { 1, 0.35, 0.35 }
        rallyCombo = rallyCombo + 1
    end

    if ball.x - ball.r < 12 and p1.shieldActive then
        p1.shieldActive = false
        ball.x = 12 + ball.r
        ball.vx = math.abs(ball.vx)
        triggerShake(0.2, 6)
        spawnParticles(12, ball.y, 0.3, 0.85, 1, 24)
    elseif ball.x < 0 then
        p1.lives = p1.lives - 1
        triggerShake(0.3, 10)
        spawnParticles(10, ball.y, 0.3, 0.7, 1, 30)
        if p1.lives <= 0 then endRound(2) else resetBall(1) end
    end

    if ball.x + ball.r > screenWidth - 12 and p2.shieldActive then
        p2.shieldActive = false
        ball.x = screenWidth - 12 - ball.r
        ball.vx = -math.abs(ball.vx)
        triggerShake(0.2, 6)
        spawnParticles(screenWidth - 12, ball.y, 1, 0.4, 0.4, 24)
    elseif ball.x > screenWidth then
        p2.lives = p2.lives - 1
        triggerShake(0.3, 10)
        spawnParticles(screenWidth - 10, ball.y, 1, 0.35, 0.35, 30)
        if p2.lives <= 0 then endRound(1) else resetBall(-1) end
    end
end

function endRound(roundWinner)
    local pointsEarned = 1
    if roundWinner == 1 then
        pointsEarned = 1 + p1Stats.hazardBonus
        p1Points = p1Points + pointsEarned
        roundLoser = 2
    else
        pointsEarned = 1 + p2Stats.hazardBonus
        p2Points = p2Points + pointsEarned
        roundLoser = 1
    end

    if currentRound >= totalRounds then
        gameState = "match_over"
        if p1Points > p2Points then
            matchWinner = 1
            statusMessage = "PLAYER 1 (BLUE) WINS!"
        elseif p2Points > p1Points then
            matchWinner = 2
            statusMessage = "PLAYER 2 (RED) WINS!"
        else
            matchWinner = 0
            statusMessage = "MATCH DRAW!"
        end
    else
        battleMusic:pause()
        canReroll = true
        pickRandomModifiers()
        gameState = "choose_modifier"
        statusMessage = "PLAYER " .. roundWinner .. " WINS ROUND " .. currentRound .. " (+" .. pointsEarned .. " PTS)!"
        draftMusic:play()
    end
end

function applyModifier(mod)
    local loserStats = (roundLoser == 1) and p1Stats or p2Stats
    local winnerStats = (roundLoser == 1) and p2Stats or p1Stats

    if mod.type == "haz" then
        loserStats.hazardBonus = loserStats.hazardBonus + 1
    end

    local modId = mod.id
    if modId == "longer_paddle" then
        loserStats.h = math.min(250, loserStats.h + 32)
    elseif modId == "faster_speed" then
        loserStats.speed = loserStats.speed + 110
    elseif modId == "extra_life" then
        loserStats.maxLives = math.min(4, loserStats.maxLives + 1)
    elseif modId == "power_shot" then
        loserStats.power = math.min(1.45, loserStats.power + 0.15)
    elseif modId == "goal_shield" then
        loserStats.shield = true
    elseif modId == "shrink_rival" then
        winnerStats.h = math.max(55, winnerStats.h - 28)
    elseif modId == "bigger_arena" then
        arenaTop = math.max(48, arenaTop - 10)
        arenaBottom = math.min(screenHeight - 12, arenaBottom + 10)
    elseif modId == "smaller_ball" then
        ballRadius = math.max(4, ballRadius - 2)
    elseif modId == "center_bumper" then
        local arenaCenter = (arenaTop + arenaBottom) / 2
        local currentH = bumper and (bumper.h + 30) or 80
        bumper = { x = screenWidth / 2 - 12, y = arenaCenter - currentH / 2, w = 24, h = currentH }
        bumperSpeed = bumperSpeed + 95
    elseif modId == "turbo_ball" then
        baseBallSpeed = baseBallSpeed + 95
    elseif modId == "heavy_gravity" then
        gravityPull = gravityPull + 240
    elseif modId == "chaos_bounce" then
        chaosSpin = true
    end

    draftMusic:stop()
    battleMusic:play()
    currentRound = currentRound + 1
    beginPlayWithCountdown()
end

function love.mousepressed(x, y, button)
    if button ~= 1 then return end

    if gameState == "menu" then
        if cupid.pointInside(startBtn, x, y) then
            gameState = "select_rounds"
        end
    elseif gameState == "select_rounds" then
        for _, btn in ipairs(roundBtns) do
            if cupid.pointInside(btn, x, y) then
                prepareMatch(btn.rounds)
            end
        end
    elseif gameState == "select_superpower" then
        for _, btn in ipairs(superpowerBtns) do
            if cupid.pointInside(btn, x, y) then
                if pickingPlayer == 1 then
                    p1Stats.superpower = btn.id
                    pickingPlayer = 2
                else
                    p2Stats.superpower = btn.id
                    menuMusic:stop()
                    battleMusic:play()
                    beginPlayWithCountdown()
                end
                return
            end
        end
    elseif gameState == "choose_modifier" then
        if canReroll and cupid.pointInside(rerollBtn, x, y) then
            canReroll = false
            pickRandomModifiers()
            return
        end

        for _, btn in ipairs(activeModifierBtns) do
            if cupid.pointInside(btn, x, y) then
                applyModifier(btn)
            end
        end
    end
end

function love.keypressed(key)
    if gameState == "playing" then
        if key == "d" then
            activateSuperpower(p1, true)
        elseif key == "left" then
            activateSuperpower(p2, false)
        end
    elseif key == "space" and gameState == "match_over" then
        battleMusic:stop()
        gameState = "menu"
        menuMusic:play()
    end
end

function drawButton(btn, r, g, b, textOffsetY)
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", btn.x + 3, btn.y + 4, btn.w, btn.h, 8, 8)

    love.graphics.setColor(r, g, b)
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8, 8)

    love.graphics.setColor(1, 1, 1, 0.45)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 8, 8)

    love.graphics.setFont(uiFont)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(btn.text, btn.x, btn.y + (textOffsetY or 16), btn.w, "center")
end

function drawPowerCard(btn, r, g, b)
    love.graphics.setColor(0, 0, 0, 0.55)
    love.graphics.rectangle("fill", btn.x + 3, btn.y + 4, btn.w, btn.h, 8, 8)

    love.graphics.setColor(r, g, b)
    love.graphics.rectangle("fill", btn.x, btn.y, btn.w, btn.h, 8, 8)

    love.graphics.setColor(1, 1, 1, 0.45)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", btn.x, btn.y, btn.w, btn.h, 8, 8)

    love.graphics.setFont(uiFont)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(btn.title, btn.x + 6, btn.y + 10, btn.w - 12, "center")

    love.graphics.setFont(smallFont)
    love.graphics.setColor(1, 1, 1, 0.88)
    love.graphics.printf(btn.desc, btn.x + 6, btn.y + 54, btn.w - 12, "center")
end

function drawArcadeCabinetOverlay()
    love.graphics.setColor(0, 0, 0, 0.14)
    for y = 0, screenHeight, 4 do
        love.graphics.rectangle("fill", 0, y, screenWidth, 2)
    end

    love.graphics.setColor(0.3, 0.7, 1, 0.25)
    love.graphics.setLineWidth(4)
    love.graphics.rectangle("line", 2, 2, screenWidth - 4, screenHeight - 4, 12, 12)
end

function love.draw()
    love.graphics.clear(0.05, 0.06, 0.09)

    if gameState == "menu" then
        love.graphics.setColor(0.15, 0.45, 1, 0.1)
        love.graphics.rectangle("fill", 0, 0, screenWidth / 2, screenHeight)
        love.graphics.setColor(1, 0.2, 0.2, 0.1)
        love.graphics.rectangle("fill", screenWidth / 2, 0, screenWidth / 2, screenHeight)

        love.graphics.setFont(titleFont)
        love.graphics.setColor(0.95, 0.3, 0.65, 0.3)
        love.graphics.printf("PONG 2", 3, screenHeight / 2 - 142, screenWidth, "center")
        love.graphics.setColor(0.95, 0.3, 0.65)
        love.graphics.printf("PONG 2", 0, screenHeight / 2 - 145, screenWidth, "center")

        love.graphics.setFont(uiFont)
        love.graphics.setColor(0.3, 0.65, 1)
        love.graphics.printf("PLAYER 1 (BLUE)  •  W / S  (Power: D)", 0, screenHeight / 2 - 55, screenWidth, "center")

        love.graphics.setColor(1, 0.35, 0.35)
        love.graphics.printf("PLAYER 2 (RED)  •  UP / DOWN  (Power: LEFT)", 0, screenHeight / 2 - 25, screenWidth, "center")

        drawButton(startBtn, 0.91, 0.29, 0.6, 17)
        drawArcadeCabinetOverlay()
        return
    end

    if gameState == "select_rounds" then
        love.graphics.setFont(headingFont)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("SELECT STAGE LENGTH", 0, screenHeight / 2 - 65, screenWidth, "center")

        for _, btn in ipairs(roundBtns) do
            drawButton(btn, 0.22, 0.52, 0.88, 16)
        end
        drawArcadeCabinetOverlay()
        return
    end

    if gameState == "select_superpower" then
        local isP1 = (pickingPlayer == 1)
        love.graphics.setColor(isP1 and 0.1 or 0.85, isP1 and 0.35 or 0.15, isP1 and 0.85 or 0.15, 0.22)
        love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)

        love.graphics.setFont(headingFont)
        love.graphics.setColor(isP1 and 0.35 or 1, isP1 and 0.7 or 0.35, isP1 and 1 or 0.35)
        local label = isP1 and "PLAYER 1 (BLUE) — CHOOSE SUPERPOWER" or "PLAYER 2 (RED) — CHOOSE SUPERPOWER"
        love.graphics.printf(label, 0, screenHeight / 2 - 95, screenWidth, "center")

        love.graphics.setFont(smallFont)
        love.graphics.setColor(0.85, 0.9, 1)
        local keyHint = isP1 and "Press [D] during battle to activate (10s Cooldown)" or "Press [LEFT ARROW] during battle to activate (10s Cooldown)"
        love.graphics.printf(keyHint, 0, screenHeight / 2 - 58, screenWidth, "center")

        for _, btn in ipairs(superpowerBtns) do
            drawPowerCard(btn, isP1 and 0.18 or 0.78, isP1 and 0.45 or 0.22, isP1 and 0.85 or 0.22)
        end
        drawArcadeCabinetOverlay()
        return
    end

    love.graphics.push()
    if shakeTimer > 0 then
        local dx = love.math.random(-shakeIntensity, shakeIntensity)
        local dy = love.math.random(-shakeIntensity, shakeIntensity)
        love.graphics.translate(dx, dy)
    end

    love.graphics.setColor(0.35, 0.45, 0.65)
    love.graphics.rectangle("fill", 0, arenaTop - 4, screenWidth, 4)
    love.graphics.rectangle("fill", 0, arenaBottom, screenWidth, 4)

    love.graphics.setColor(0.25, 0.28, 0.38)
    for y = arenaTop + 10, arenaBottom - 20, 28 do
        love.graphics.rectangle("fill", screenWidth / 2 - 2, y, 4, 14, 2, 2)
    end

    if rallyCombo >= 3 and gameState == "playing" then
        love.graphics.setFont(headingFont)
        love.graphics.setColor(1, 1, 1, 0.14)
        love.graphics.printf(rallyCombo .. " HIT COMBO!", 0, (arenaTop + arenaBottom) / 2 - 15, screenWidth, "center")
    end

    if p1.shieldActive then
        love.graphics.setColor(0.25, 0.8, 1, 0.75)
        love.graphics.rectangle("fill", 8, arenaTop, 5, arenaBottom - arenaTop, 2, 2)
    end
    if p2.shieldActive then
        love.graphics.setColor(1, 0.35, 0.35, 0.75)
        love.graphics.rectangle("fill", screenWidth - 13, arenaTop, 5, arenaBottom - arenaTop, 2, 2)
    end

    if bumper then
        love.graphics.setColor(0.95, 0.65, 0.2, 0.25)
        love.graphics.rectangle("fill", bumper.x - 4, bumper.y - 4, bumper.w + 8, bumper.h + 8, 8, 8)
        love.graphics.setColor(0.95, 0.65, 0.2)
        love.graphics.rectangle("fill", bumper.x, bumper.y, bumper.w, bumper.h, 6, 6)
    end

    for _, p in ipairs(particles) do
        local alpha = p.life / p.maxLife
        love.graphics.setColor(p.r, p.g, p.b, alpha)
        love.graphics.circle("fill", p.x, p.y, p.size * alpha)
    end

      if p1.cloneTimer > 0 then
        love.graphics.setColor(0.25, 0.6, 1, 0.45)
        love.graphics.rectangle("fill", p1.x, p1.cloneY, p1.w, p1.h, 6, 6)
    end

    love.graphics.setColor(0.2, 0.55, 1, p1.smashPrimed and 0.65 or 0.25)
    love.graphics.rectangle("fill", p1.x - 4, p1.y - 4, p1.w + 8, p1.h + 8, 8, 8)
    love.graphics.setColor(p1.smashPrimed and 0.5 or 0.25, p1.smashPrimed and 0.9 or 0.6, 1)
    love.graphics.rectangle("fill", p1.x, p1.y, p1.w, p1.h, 6, 6)

    if p2.cloneTimer > 0 then
        love.graphics.setColor(1, 0.3, 0.3, 0.45)
        love.graphics.rectangle("fill", p2.x, p2.cloneY, p2.w, p2.h, 6, 6)
    end

    love.graphics.setColor(1, 0.25, 0.25, p2.smashPrimed and 0.65 or 0.25)
    love.graphics.rectangle("fill", p2.x - 4, p2.y - 4, p2.w + 8, p2.h + 8, 8, 8)
    love.graphics.setColor(1, p2.smashPrimed and 0.6 or 0.3, p2.smashPrimed and 0.2 or 0.3)
    love.graphics.rectangle("fill", p2.x, p2.y, p2.w, p2.h, 6, 6)

    for i, node in ipairs(ballTrail) do
        local ratio = 1 - (i / (#ballTrail + 1))
        love.graphics.setColor(node.color[1], node.color[2], node.color[3], ratio * 0.35)
        love.graphics.circle("fill", node.x, node.y, node.r * (0.4 + 0.6 * ratio))
    end

    local br, bg, bb = ball.color[1], ball.color[2], ball.color[3]
    if ball.freezeTimer > 0 then br, bg, bb = 0.4, 0.95, 1 end
    love.graphics.setColor(br, bg, bb, 0.3)
    love.graphics.circle("fill", ball.x, ball.y, ball.r + 5)
    love.graphics.setColor(br, bg, bb)
    love.graphics.circle("fill", ball.x, ball.y, ball.r)

    love.graphics.pop()

    love.graphics.setFont(uiFont)
    love.graphics.setColor(0.35, 0.7, 1)
    local p1BonusText = p1Stats.hazardBonus > 0 and (" (+" .. (1 + p1Stats.hazardBonus) .. "/win)") or ""
    love.graphics.print("1UP  LIVES:" .. p1.lives .. "  PTS:" .. p1Points .. p1BonusText, 25, 14)

    love.graphics.setColor(1, 0.85, 0.25)
    love.graphics.printf("STAGE " .. currentRound .. " / " .. totalRounds, 0, 14, screenWidth, "center")

    love.graphics.setColor(1, 0.4, 0.4)
    local p2BonusText = p2Stats.hazardBonus > 0 and (" (+" .. (1 + p2Stats.hazardBonus) .. "/win)") or ""
    love.graphics.printf("2UP  LIVES:" .. p2.lives .. "  PTS:" .. p2Points .. p2BonusText, 0, 14, screenWidth - 25, "right")

    love.graphics.setFont(smallFont)
    love.graphics.setColor(0.5, 0.8, 1)
    local p1CdText = (p1.cooldown <= 0) and "[D] POWER READY!" or string.format("[D] COOLDOWN: %.1fs", p1.cooldown)
    love.graphics.print(p1CdText, 25, 38)

    love.graphics.setColor(1, 0.55, 0.55)
    local p2CdText = (p2.cooldown <= 0) and "[LEFT] POWER READY!" or string.format("[LEFT] COOLDOWN: %.1fs", p2.cooldown)
    love.graphics.printf(p2CdText, 0, 38, screenWidth - 25, "right")

    if gameState == "countdown" then
        love.graphics.setFont(titleFont)
        love.graphics.setColor(1, 0.85, 0.25)
        local countNum = math.ceil(countdownTimer)
        love.graphics.printf(tostring(countNum), 0, (arenaTop + arenaBottom) / 2 - 35, screenWidth, "center")

        love.graphics.setFont(smallFont)
        love.graphics.setColor(1, 1, 1, 0.85)
        love.graphics.printf("GET READY!", 0, (arenaTop + arenaBottom) / 2 + 25, screenWidth, "center")
    end

    if gameState == "choose_modifier" then
        if roundLoser == 1 then
            love.graphics.setColor(0.1, 0.35, 0.85, 0.68)
        else
            love.graphics.setColor(0.85, 0.15, 0.15, 0.68)
        end
        love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)

        love.graphics.setFont(headingFont)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf(statusMessage, 0, screenHeight / 2 - 122, screenWidth, "center")

        love.graphics.setFont(uiFont)
        local loserColorName = (roundLoser == 1) and "BLUE" or "RED"
        love.graphics.printf("PLAYER " .. roundLoser .. " (" .. loserColorName .. ") — SELECT POWER-UP:", 0, screenHeight / 2 - 78, screenWidth, "center")

        for _, btn in ipairs(activeModifierBtns) do
            if btn.type == "adv" then
                drawPowerCard(btn, 0.15, 0.65, 0.38)
            else
                drawPowerCard(btn, 0.88, 0.42, 0.12)
            end
        end

        if canReroll then
            drawButton(rerollBtn, 0.25, 0.3, 0.42, 11)
        else
            drawButton({ x = rerollBtn.x, y = rerollBtn.y, w = rerollBtn.w, h = rerollBtn.h, text = "REROLL USED" }, 0.15, 0.17, 0.22, 11)
        end
    elseif gameState == "match_over" then
        if matchWinner == 1 then
            love.graphics.setColor(0.1, 0.35, 0.85, 0.68)
        elseif matchWinner == 2 then
            love.graphics.setColor(0.85, 0.15, 0.15, 0.68)
        else
            love.graphics.setColor(0.1, 0.1, 0.15, 0.78)
        end
        love.graphics.rectangle("fill", 0, 0, screenWidth, screenHeight)

        local boxW, boxH = 460, 185
        local boxX, boxY = (screenWidth - boxW) / 2, (screenHeight - boxH) / 2
        love.graphics.setColor(0.08, 0.09, 0.13, 0.88)
        love.graphics.rectangle("fill", boxX, boxY, boxW, boxH, 12, 12)
        love.graphics.setColor(1, 0.85, 0.25, 0.6)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", boxX, boxY, boxW, boxH, 12, 12)

        love.graphics.setFont(headingFont)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf(statusMessage, boxX, boxY + 30, boxW, "center")

        love.graphics.setFont(uiFont)
        love.graphics.printf("FINAL SCORE:  " .. p1Points .. "  -  " .. p2Points, boxX, boxY + 84, boxW, "center")

        if math.floor(blinkTimer * 2.5) % 2 == 0 then
            love.graphics.setFont(smallFont)
            love.graphics.setColor(1, 0.85, 0.25)
            love.graphics.printf("PRESS SPACE TO CONTINUE", boxX, boxY + 134, boxW, "center")
        end
    end

    drawArcadeCabinetOverlay()
end
