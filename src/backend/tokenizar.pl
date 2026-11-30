:- module(tokenizar, [tokenizar/2, texto_a_atomo/2]).

% --- Conocimiento: caracteres que actúan como separador ---
separador('.'). separador(','). separador('!'). separador('?'). separador(';').
separador(':'). separador('«'). separador('»'). separador('('). separador(')').
separador('"'). separador('-').

% --- Lógica: normalizar la entrada a un átomo ---
texto_a_atomo(N, A) :- number(N), !, atom_number(A, N).
texto_a_atomo(T, T) :- atom(T), !.
texto_a_atomo(S, A) :- string(S), atom_string(A, S).

% --- Lógica: tokenizar una oración ---
% Incluye todo espacio en blanco (espacio, salto de línea, tabulador, etc.)
% para que no quede pegado a los tokens.
separadores_string(S) :-
    findall(C, separador(C), Cs0),
    string_chars(S, [' ', '\n', '\t', '\r', '\f', '\v'|Cs0]).

tokenizar(Entrada, Tokens) :-
    texto_a_atomo(Entrada, Atom),
    atom_string(Atom, Texto),
    separadores_string(Seps),
    split_string(Texto, Seps, Seps, Partes0),
    exclude(==(""), Partes0, Partes),
    maplist(token_de_texto, Partes, Tokens).

token_de_texto(Parte, Token) :-
    atom_string(Atom, Parte),
    downcase_atom(Atom, Minus),
    texto_a_atomo(Minus, Token).
