:- module(detector, [detectar/2, resolver_hallazgos/2]).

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

% --- Prioridades y resolución de conflictos ---
% Un tramo de tokens se explica por un solo error. Cuando dos hallazgos
% solapan (p. ej. la elisión "je a" y el auxiliar de "a allé"), gana la regla
% de mayor prioridad. El criterio no es la gravedad sino la dependencia: la
% regla que reescribe la palabra de la que otra depende va primero. La elisión
% es de superficie (depende de la palabra siguiente), así que cede.
prioridad_declarada(passe_compose,   50).
prioridad_declarada(subjuntivo,      50).
prioridad_declarada(concordancia_sv, 40).
prioridad_declarada(edad,            40).
prioridad_declarada(elision,         10).

% prioridad(+Tipo, -Peso). Determinista: la declarada o 20 por defecto.
% El valor por defecto queda por encima de la elisión para que una regla nueva
% no quede silenciosamente por debajo de una regla de superficie.
prioridad(Tipo, Peso) :-
    (   prioridad_declarada(Tipo, P)
    ->  Peso = P
    ;   Peso = 20
    ).

% resolver_hallazgos(+Crudos, -Coherentes)
% Ordena por prioridad y descarta los hallazgos que solapan con uno ya
% aceptado. Conserva el orden de aparición en el texto.
resolver_hallazgos(Crudos, Coherentes) :-
    maplist(clave_conflicto, Crudos, Pares),
    msort(Pares, Ordenados),
    aceptar_sin_solape(Ordenados, [], Aceptados),
    ordenar_hallazgos(Aceptados, Coherentes).

% Clave de orden separada del hallazgo:
%   -P  prioridad alta primero
%    D  empieza antes primero
%   -H  a igual inicio, el más largo primero
clave_conflicto(hallazgo(T, D, H, R), clave(NegP, D, NegH)-hallazgo(T, D, H, R)) :-
    prioridad(T, P),
    NegP is -P,
    NegH is -H.

aceptar_sin_solape([], _, []).
aceptar_sin_solape([_-hallazgo(T, D, H, R)|Resto], Vistos, Out) :-
    (   solapa(D-H, Vistos)
    ->  aceptar_sin_solape(Resto, Vistos, Out)
    ;   Out = [hallazgo(T, D, H, R)|Out2],
        aceptar_sin_solape(Resto, [D-H|Vistos], Out2)
    ).

% Intersección real de tramos [D,H): los adyacentes (D =:= H2) no solapan.
solapa(D-H, Vistos) :-
    member(D2-H2, Vistos),
    D < H2,
    D2 < H.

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
