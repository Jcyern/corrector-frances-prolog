:- module(tokenizar,
          [ tokenizar/2,
            tokenizar_con_pos/2,
            palabras_de_tokens/2,
            texto_a_atomo/2
          ]).

% --- Conocimiento: caracteres que actúan como separador ---
% El apóstrofo (ASCII o tipográfico) NO es separador: forma parte de la palabra
% ("j'ai", "l'homme"). Los tipográficos se normalizan a ASCII en normalizar_chars/2.
separador('.'). separador(','). separador('!'). separador('?'). separador(';').
separador(':'). separador('«'). separador('»'). separador('('). separador(')').
separador('"'). separador('-'). separador('“'). separador('”'). separador('…').
separador('–'). separador('—').

% --- Lógica: normalizar la entrada a un átomo ---
texto_a_atomo(N, A) :- number(N), !, atom_number(A, N).
texto_a_atomo(T, T) :- atom(T), !.
texto_a_atomo(S, A) :- string(S), atom_string(A, S).

% --- Lógica: tokenizar conservando posición ---
% tok(Palabra, TokIni, TokFin, CharIni, CharFin)
%   TokIni/TokFin   : intervalo [Ini,Fin) de índices en la lista de tokens.
%   CharIni/CharFin : intervalo [Ini,Fin) de posiciones en el texto original.
% Los offsets de carácter se refieren al texto ORIGINAL (con su grafía);
% el átomo del token se normaliza a minúsculas.
tokenizar_con_pos(Entrada, Toks) :-
    texto_a_atomo(Entrada, Atom),
    atom_string(Atom, Texto),
    string_chars(Texto, Chars0),
    normalizar_chars(Chars0, Chars),
    segmentos(Chars, 0, Segs),
    numerar(Segs, 0, Toks).

% Unifica apóstrofos tipográficos con el ASCII para no romper palabras como
% "j’ai" o "l’homme". Ambas grafías ocupan un solo carácter, así que los
% offsets de carácter siguen siendo válidos sobre el texto original.
normalizar_chars([], []).
normalizar_chars(['’'|Cs], ['\''|Out]) :- !, normalizar_chars(Cs, Out).
normalizar_chars(['‘'|Cs], ['\''|Out]) :- !, normalizar_chars(Cs, Out).
normalizar_chars([C|Cs], [C|Out]) :- normalizar_chars(Cs, Out).

% --- Lógica: tokenizar a lista de átomos (compatibilidad) ---
tokenizar(Entrada, Palabras) :-
    tokenizar_con_pos(Entrada, Toks),
    palabras_de_tokens(Toks, Palabras).

palabras_de_tokens([], []) :- !.
palabras_de_tokens([tok(P, _, _, _, _)|Ts], [P|Ps]) :-
    palabras_de_tokens(Ts, Ps).

% --- Auxiliares internos ---

es_separador(C) :-
    memberchk(C, [' ', '\n', '\t', '\r', '\f', '\v',
                  '\u00A0', '\u202F', '\u2009']),
    !.
es_separador(C) :-
    separador(C),
    !.

% segmentos(+Chars, +Pos, -Segs)
% Segs = [seg(SubChars, CharIni, CharFin)]
segmentos([], _, []) :- !.
segmentos([C|Cs], I, Segs) :-
    (   es_separador(C)
    ->  I1 is I + 1,
        segmentos(Cs, I1, Segs)
    ;   tomar_segmento([C|Cs], I, C, Sub, Fin, Resto),
        Segs = [seg(Sub, I, Fin)|Segs2],
        segmentos(Resto, Fin, Segs2)
    ).

% tomar_segmento(+Chars, +Ini, +Prev, -Sub, -Fin, -Resto)
tomar_segmento([], Fin, _, [], Fin, []) :- !.
tomar_segmento([C|Cs], I, Prev, Sub, Fin, Resto) :-
    (   punto_decimal(C, Prev, Cs)
    ->  Sub = [C|Sub2],
        I1 is I + 1,
        tomar_segmento(Cs, I1, C, Sub2, Fin, Resto)
    ;   es_separador(C)
    ->  Sub = [], Fin = I, Resto = [C|Cs]
    ;   Sub = [C|Sub2],
        I1 is I + 1,
        tomar_segmento(Cs, I1, C, Sub2, Fin, Resto)
    ).

% Un punto entre dígitos pertenece al número ("3.5"), no separa oraciones.
punto_decimal('.', Prev, [Sig|_]) :-
    digito(Prev),
    digito(Sig).

digito(C) :- C @>= '0', C @=< '9'.

% numerar(+Segs, +TokIdx, -Toks): asigna índice de token y normaliza a minúsculas.
numerar([], _, []) :- !.
numerar([seg(Sub, CI, CF)|Segs], TI, [tok(Palabra, TI, TI1, CI, CF)|Toks]) :-
    atom_chars(A, Sub),
    downcase_atom(A, Palabra),
    TI1 is TI + 1,
    numerar(Segs, TI1, Toks).
