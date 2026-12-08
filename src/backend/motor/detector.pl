:- module(detector, [detectar/2]).

:- use_module('../texto/tokenizar').
:- use_module('../gramatica/gramatica').
:- use_module('../conocimiento/lexico').
:- use_module('../conocimiento/conjugaciones').
:- use_module(reglas/elision).
:- use_module(reglas/subjuntivo).
:- use_module(reglas/concordancia_sv).
:- use_module(reglas/passe_compose).

% --- Registro de reglas (base de conocimiento del motor) ---
% regla(+Tipo, +Nivel, +Detector)
%   Nivel ∈ tokens | ast | ambos
%   Detector = Modulo:Nombre  (se invoca con call/3 según el nivel)
regla(edad,            tokens, detector:detector_edad).
regla(elision,         tokens, elision:detectar_elision_tokens).
regla(subjuntivo,      ast,    subjuntivo:detectar_subjuntivo).
regla(concordancia_sv, ast,    concordancia_sv:detectar_concordancia_sv).
regla(passe_compose,   ast,    passe_compose:detectar_passe_compose).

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

% --- Detector de edad: "X être N ans" -> "X avoir N ans" ---
% Cubre todas las personas con pronombre sujeto: je suis, tu es,
% il/elle/on est, nous sommes, vous êtes, ils/elles sont.
% Exige la palabra "ans" y una edad entera: "tu es 25 pommes" o
% "il est 3.5 ans" no son el error buscado.

% ser_pronombre(+Pronombre, +FormaDeEtre)
% El verbo es la forma de être correspondiente a esa persona.
ser_pronombre(Pron, FormaSer) :-
    lexico:pronombre(Pron, Num, Per),
    conjugaciones:conj(etre, presente, indicativo, Num, Per, FormaSer).

% reemplazo_edad(+Pronombre, -Reemplazo)
% "je" exige elisión ("j'ai"); el resto conserva el pronombre y conjuga avoir.
reemplazo_edad(je, ['j\'ai']).
reemplazo_edad(Pron, [Pron, FormaAvoir]) :-
    dif(Pron, je),
    lexico:pronombre(Pron, Num, Per),
    conjugaciones:conj(avoir, presente, indicativo, Num, Per, FormaAvoir).

patron_edad(Toks, TokIni, TokFin, Reemplazo) :-
    append(_, [tok(Pron, IP, _, _, _),
               tok(Verbo, IV, _, _, _),
               tok(E, _, _, _, _),
               tok(ans, _, _, _, _)|_], Toks),
    ser_pronombre(Pron, Verbo),
    atom_number(E, Edad),
    integer(Edad),
    TokIni = IP,
    TokFin is IV + 1,
    reemplazo_edad(Pron, Reemplazo).

detector_edad(Toks, Hallazgos) :-
    findall(hallazgo(edad, TokIni, TokFin, Reemplazo),
        patron_edad(Toks, TokIni, TokFin, Reemplazo),
        Hallazgos).
