:- module(gramatica, [parsear/2]).

:- use_module('../conocimiento/lexico').
:- use_module('../conocimiento/conjugaciones').
:- use_module(ast_gram).

% parsear(+Toks, -AST)
%   Toks = [tok(Palabra, TokIni, TokFin, CharIni, CharFin)]
%   AST  = oracion(SN, SV, Sub, span(I,F)) | ninguno
%
% Contrato:
%   - Todo nodo lleva span(Ini,Fin) = índices [Ini,Fin) de la lista de Toks.
%   - El parser es PERMISIVO: no unifica sujeto↔verbo, solo captura rasgos.
%   - Una palabra desconocida produce rasgos `desc`, nunca un fallo de parseo.
%   - parsear/2 SIEMPRE acierta: si no hay parse, devuelve `ninguno`.
%
% La oración se busca a partir de cualquier sufijo de Toks y se prefiere un
% parse que contenga subordinada. Así `je me appelle et il faut que tu viens`
% también expone la subordinada aunque empiece con otra cláusula. Los índices
% de los tok/5 son absolutos, de modo que los spans siguen siendo válidos.
parsear(Toks, AST) :-
    findall(A,
        ( append(_, Sufijo, Toks),
          catch(phrase(oracion(A), Sufijo, _), _, fail)
        ),
        Candidatos),
    (   member(A, Candidatos), contiene_sub(A)
    ->  AST = A
    ;   Candidatos = [A|_]
    ->  AST = A
    ;   AST = ninguno
    ).

% contiene_sub(+AST): ¿hay una subordinada en algún punto del árbol?
% El recorrido lo aporta ast_gram; así un nodo nuevo solo se declara allí.
contiene_sub(AST) :-
    once(ast_gram:ast_nodos(AST, sub(_, _, _))).

% --- Gramática (DCG) ---

% Caso especial: el tokenizador no separa el apóstrofo, así que "j'ai" llega
% como un único token. El sujeto (je) y el auxiliar (ai) comparten span para
% que la regla sepa que la corrección debe reemplazar "j'ai" por "je suis".
oracion(oracion(sn(je, sg, 1, span(I, I1)),
                sv(verbo_compuesto(aux(ai, avoir, sg, 1, span(I, I1)),
                                   part(FormaPart, Lemma, Gen, NumP, span(IP, FP)),
                                   span(I, FP)),
                   sg, 1, span(I, FP)),
                ninguno,
                span(I, FP))) -->
    [tok('j\'ai', I, I1, _, _), tok(FormaPart, IP, FP, _, _)],
    { participio(Lemma, FormaPart, Gen, NumP) }.

oracion(oracion(SN, SV, Sub, span(I, F))) -->
    sn(SN),
    sv(SV),
    sub_opcional(Sub),
    { span_de(SN, I, _),
      (   Sub == ninguno
      ->  span_de(SV, _, F)
      ;   span_de(Sub, _, F)
      )
    }.

sn(sn(Pron, Num, Per, span(I, I1))) -->
    [tok(Pron, I, I1, _, _)],
    { lexico:pronombre(Pron, Num, Per) }.

% Verbo compuesto: auxiliar + participio. Esta cláusula va ANTES de la simple
% porque parsear/2 tolera tokens sobrantes: si la simple fuera primero,
% "il a allé" se quedaría en sv(a) y el participio se perdería.
sv(sv(verbo_compuesto(aux(FA, Tipo, Num, Per, span(IA, FAux)),
                      part(FormaPart, Lemma, Gen, NumP, span(IP, FP)),
                      span(IA, FP)),
       Num, Per, span(IA, FP))) -->
    [tok(FA, IA, FAux, _, _), tok(FormaPart, IP, FP, _, _)],
    { forma_auxiliar(FA, Tipo, Num, Per),
      participio(Lemma, FormaPart, Gen, NumP) }.

sv(sv(Verbo, Num, Per, span(I, I1))) -->
    [tok(Forma, I, I1, _, _)],
    { Verbo = verbo(Forma, Lemma, Tiempo, Modo, Num, Per, span(I, I1)),
      rasgos_verbo(Forma, Lemma, Tiempo, Modo, Num, Per)
    }.

sub_opcional(ninguno) --> [].
sub_opcional(Sub)     --> sub(Sub).

sub(sub(que, Oracion, span(I, F))) -->
    [tok(que, I, _, _, _)],
    oracion(Oracion),
    { span_de(Oracion, _, F) }.

% --- Rasgos del verbo ---
% El orden importa: una forma ambigua entre modos (p. ej. "parle") se lee
% como indicativo. El detector la comparará con el subjuntivo de la misma
% persona y, si coinciden, no emitirá hallazgo.
rasgos_verbo(Forma, Lemma, presente, indicativo, Num, Per) :-
    conj(Lemma, presente, indicativo, Num, Per, Forma).
rasgos_verbo(Forma, Lemma, presente, subjuntivo, Num, Per) :-
    conj(Lemma, presente, subjuntivo, Num, Per, Forma).
% Fallback permisivo: palabra fuera de la tabla de conjugaciones.
rasgos_verbo(Forma, desc, desc, desc, desc, desc) :-
    \+ conj(_, _, _, _, _, Forma).

% --- Spans ---
% La tabla de spans vive en ast_gram. Esta fachada conserva el nombre local
% que usan las acciones de la DCG.
span_de(Nodo, I, F) :-
    ast_gram:ast_span(Nodo, span(I, F)).
