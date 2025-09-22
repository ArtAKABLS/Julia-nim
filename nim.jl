mutable struct Nim                          #Node im nim-Spielbaum
    active::Symbol                          #aktiver spieler
    board::Int                              #anzahl der steine
    moves::Vector{Dict{Int,Real}}           #mögliche Züge 
    children::Dict{Int, Nim}                #direkte kinderknoten
end

mutable struct GlobalState
    players::Vector{Symbol}                 #spieler insgesamt
    moves::Vector{Dict{Int, Real}}          # 1->Inf, 2->Inf man darf die zuege 1 oder 2 wegnehmen beliebig oft ausfuehren
    winCondition::Function                  #Funktion die entscheidet, ob übergebene Nim-Struktur als gewonnen gilt
    root::Nim                               #wurzel
    gameStates::Dict{Nim, Real}             #alle gewerteten spielstände bzw. Nim => Ausgangswert des Nim
end

#Konstrktor für den Typ GlobalState
function GlobalState(players, moves, winCondition, board)
    root = Nim(players[1], board, moves, Dict{Int,Nim}())
    return GlobalState(players, moves, winCondition, root, Dict())
end



"""
Funktion die rekursiv den Gewinner eines Nim-Spiels berechnet, falls es eine Gewinnstrategie für das aktuelle Spielbrett gibt.

Input:  gState:  globale Brettstruktur
        state :  aktuelle Spielstruktur

Output: Real  :  -1 falls Spieler :P1 eine Gewinnstrategie besitzt
                  1 falls Spieler :P2 eine Gewinnstrategie besitzt
"""

function minMax(gState::GlobalState, state::Nim)::Real

    if haskey(gState.gameStates, state)
        return gState.gameStates[state]
    end

    if gState.winCondition(state)
        if state.active == gState.players[1]            
            gState.gameStates[state] = -1
            return -1
        else
            gState.gameStates[state] = 1
            return 1
        end
    end

    if state.active == gState.players[1]
        if all(value -> value < 1, values(state.moves[1]))                  #falls ALLE key => value paare in moves 0 sind (keine möglichen Züge übrig)
            gState.gameStates[state] = 0
            return 0
        end
        maxeval = -1
        for move in keys(state.moves[1])                                    #führe MinMax auf alle kinderknoten aus falls Züge in moves verfügbar sind
            if state.moves[1][move] == 0
                continue
            end
            eval = minMax(gState, updateState(gState, state, move))
            maxeval = max(maxeval, eval)
        end
        gState.gameStates[state] = maxeval
        return maxeval
    else
        if all(value -> value < 1, values(state.moves[2]))
            gState.gameStates[state] = 0
            return 0
        end
        mineval = 1
        for move in keys(state.moves[2])
            if state.moves[2][move] == 0
                continue
            end
            eval = minMax(gState, updateState(gState, state, move))
            mineval = min(mineval, eval)
        end 
        gState.gameStates[state] = mineval
        return mineval   
    end
end



"""
Funktion die rekursiv den Gewinner eines Nim-Spiels berechnet, falls es eine Gewinnstrategie für das aktuelle Spielbrett gibt. 
Mit der Erweiterung, dass Minimum/Maximum als Variable übergeben (gespeichert werden) und bestimmte Knoten ausgeschlossen werden können.
Dies führt zu einer Laufzeit-Verbesserung.

Input:  gState:  globale Brettstruktur
        state :  aktuelle Spielstruktur
        alpha :  bestmögliches Ergebnis für den maximierenden Spieler
        beta  :  bestmögliches Ergebnis für den minimierenden Spieler

Output: Real  :  -1 falls Spieler :P1 eine Gewinnstrategie besitzt
                  1 falls Spieler :P2 eine Gewinnstrategie besitzt
"""

function alphaBeta(gState::GlobalState, state::Nim, alpha = -1, beta = 1)::Real

    if haskey(gState.gameStates, state)
        return gState.gameStates[state]
    end

    if gState.winCondition(state)
        if state.active == gState.players[1]            
            gState.gameStates[state] = -1
            return -1
        else
            gState.gameStates[state] = 1
            return 1
        end
    end

    if state.active == gState.players[1]
        if all(value -> value < 1, values(state.moves[1]))
            gState.gameStates[state] = 0
            return 0
        end

        maxeval = -1
        for move in keys(state.moves[1])
            if state.moves[1][move] == 0
                continue
            end
            eval = alphaBeta(gState, updateState(gState, state, move), alpha, beta)
            maxeval = max(maxeval, eval)

            if maxeval > beta
                break
            end
            alpha = max(alpha, eval)
        end
        gState.gameStates[state] = maxeval
        return maxeval


    else
        if all(value -> value < 1, values(state.moves[2]))
            gState.gameStates[state] = 0
            return 0
        end

        mineval = 1
        for move in keys(state.moves[2])
            if state.moves[2][move] == 0
                continue
            end
            eval = alphaBeta(gState, updateState(gState, state, move), alpha, beta)
            mineval = min(mineval, eval)

            if mineval < alpha
                break
            end
            beta = min(beta, eval)
        end   
        gState.gameStates[state] = mineval
        return mineval
    end

end


"""
Funktion, die einen Zug in einem Nim-Spiel simuliert und den aktuellen Stand updated.
"""

function updateState(gState, state, move)

    if state.active == gState.players[1]            
        active = gState.players[2]
        board = state.board - move
        state.moves[1][move] -= 1
        children = Dict{Int, Nim}()              
    else
        active = gState.players[1]
        board = state.board - move
        state.moves[2][move] -= 1
        children = Dict{Int, Nim}()         
    end

    return Nim(active, board, state.moves, children)
end

"""
Vergleicht 2 Nim-Strukturen miteinander und gibt 
"""
function Base.isequal(a::Nim, b::Nim)
    return a.active == b.active && a.board == b.board && a.moves == b.moves
end

Base.hash(a::Nim,h::UInt) = hash((a.board,a.active,a.moves),h)


#=
moves = [Dict(5 => Inf, 11 => Inf, 10 => Inf, 2 => Inf, 14 => Inf, 3 => Inf), Dict(5 => Inf, 6 => Inf, 7 => Inf, 11 => Inf, 2 => Inf, 8 => Inf, 3 => Inf)]
winCondition = (game::Nim) -> game.board <= 0
G = GlobalState([:P1, :P2], moves, winCondition, 41)
H = GlobalState([:P1, :P2], moves, winCondition, 41)
time1 = time_ns()
println(moves)
println("Min-Max Value: ", minMax(G, G.root))
println(length(keys(G.gameStates)))
time2 = time_ns()
println((time2-time1)/10^6)
println("Alpha-Beta Value: ", alphaBeta(H, H.root))
println(length(keys(H.gameStates)))
time3 = time_ns()
println((time3-time2)/10^6)


moves = [Dict(5 => Inf, 13 => Inf, 4 => Inf, 10 => Inf, 12 => Inf, 3 => Inf), Dict(4 => Inf, 15 => Inf, 7 => Inf, 2 => Inf, 11 => Inf, 9 => Inf, 3 => Inf)]
G = GlobalState([:P1, :P2], moves, winCondition, 234)
H = GlobalState([:P1, :P2], moves, winCondition, 234)
time1 = time_ns()
println(moves)
println("Min-Max Value: ", minMax(G, G.root))
println(length(keys(G.gameStates)))
time2 = time_ns()
println((time2-time1)/10^6)
println("Alpha-Beta Value: ", alphaBeta(H, H.root))
println(length(keys(H.gameStates)))
time3 = time_ns()
println((time3-time2)/10^6)
=#
