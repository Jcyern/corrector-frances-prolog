:- module(detector, [detectar/2]).

:- use_module('../texto/tokenizar').
:- use_module(reglas/elision).

% --- Registro de reglas (base de conocimiento del motor) ---
% regla(+Tipo, +Nivel, +Detector)
%   Nivel ∈ tokens | ast | ambos
%   Detector = Modulo:Nombre  (se invoca con call/3 según el nivel)
regla(edad,    tokens, detector:detector_edad).
regla(elision, tokens, elision:detectar_elision_tokens).

% detectar(+Texto, -Hallazgos)
% Hallazgos = [hallazgo(Tipo, TokIni, TokFin, Reemplazo)]
%   TokIni/TokFin : intervalo [Ini,Fin) de tokens a sustituir.
%   Reemplazo     : lista de tokens que sustituye ese intervalo.
detectar(Texto, Hallazgos) :-
    tokenizar:tokenizar_con_pos(Texto, Toks),
    (   necesita_ast
    ->  gramatica:parsear(Toks, AST)      % se conecta en la Fase B
    ;   AST = ninguno
    ),
    findall(H,
        ( regla(_Tipo, Nivel, Detector),
          invocar(Nivel, Detector, Toks, AST, Hs),
          member(H, Hs)
        ),
        Hallazgos0),
    ordenar_hallazgos(Hallazgos0, Hallazgos).

% Presenta los hallazgos en orden de aparición en el texto (no en orden de
% regla). keysort/2 es estable: a igual posición se conserva el orden de regla.
ordenar_hallazgos(Hs, Ordenados) :-
    maplist(hallazgo_clave, Hs, Pares),
    keysort(Pares, ParesOrdenados),
    maplist(clave_hallazgo, ParesOrdenados, Ordenados).

hallazgo_clave(hallazgo(Tipo, D, H, Rep), D-hallazgo(Tipo, D, H, Rep)).
clave_hallazgo(_-Hallazgo, Hallazgo).

% ¿Alguna regla registrada requiere el árbol sintáctico?
necesita_ast :-
    regla(_, Nivel, _),
    ( Nivel == ast ; Nivel == ambos ),
    !.

invocar(tokens, Detector, Toks, _,   Hs) :- call(Detector, Toks, Hs).
invocar(ast,    Detector, _,    AST, Hs) :- call(Detector, AST, Hs).
invocar(ambos,  Detector, Toks, AST, Hs) :- call(Detector, Toks, AST, Hs).

% --- Detector de edad: "je suis X ans" ---
% Exige la palabra "ans" y una edad entera: "je suis 25 pommes" o
% "je suis 3.5 ans" no son el error buscado.
% Sustituye los tokens [je, suis] por ["j'ai"]; conserva el resto.
patron_edad(Toks, TokIni, TokFin, Edad) :-
    append(_, [tok(je, IJ, _, _, _),
               tok(suis, IS, _, _, _),
               tok(E, _, _, _, _),
               tok(ans, _, _, _, _)|_], Toks),
    atom_number(E, Edad),
    integer(Edad),
    TokIni = IJ,
    TokFin is IS + 1.

detector_edad(Toks, Hallazgos) :-
    findall(hallazgo(edad, TokIni, TokFin, ['j\'ai']),
        patron_edad(Toks, TokIni, TokFin, _),
        Hallazgos).
