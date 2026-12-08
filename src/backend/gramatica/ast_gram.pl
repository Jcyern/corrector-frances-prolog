:- module(ast_gram,
          [ ast_span/2,
            ast_hijos/2,
            ast_nodos/2
          ]).

% Operaciones genéricas sobre el AST del parser francés.
%
% El AST no tiene un esquema separado: los nodos son los términos que produce
% la DCG de gramatica.pl. Este módulo es la única tabla que sabe, para cada
% funtor:
%   - dónde empieza y termina (ast_span/2),
%   - qué subnodos contiene (ast_hijos/2).
% Añadir un nodo nuevo = una cláusula en cada tabla.
%
% Este módulo no depende del léxico ni del parser: es lógica pura sobre términos.
%
% Nota de nombre: SWI-Prolog ya incluye library(ast), por eso el módulo se
% llama ast_gram y no ast.

% ast_span(+Nodo, -span(Ini,Fin))
%   span(Ini,Fin) = índices [Ini,Fin) de la lista de tokens.
ast_span(oracion(_, _, _, S), S).
ast_span(sn(_, _, _, S), S).
ast_span(sv(_, _, _, S), S).
ast_span(verbo(_, _, _, _, _, _, S), S).
ast_span(verbo_compuesto(_, _, S), S).
ast_span(aux(_, _, _, _, S), S).
ast_span(part(_, _, _, _, S), S).
ast_span(sub(_, _, S), S).

% ast_hijos(+Nodo, -Hijos)
%   Hijos son los subnodos directos. Los átomos (p. ej. el pronombre de sn/4)
%   no son nodos y no aparecen.
ast_hijos(oracion(SN, SV, ninguno, _), [SN, SV]).
ast_hijos(oracion(SN, SV, Sub, _), [SN, SV, Sub]) :-
    Sub = sub(_, _, _).
ast_hijos(sn(_, _, _, _), []).
ast_hijos(sv(verbo_compuesto(Aux, Part, _), _, _, _), [Aux, Part]).
ast_hijos(sv(Verbo, _, _, _), [Verbo]).
ast_hijos(verbo(_, _, _, _, _, _, _), []).
ast_hijos(verbo_compuesto(Aux, Part, _), [Aux, Part]).
ast_hijos(aux(_, _, _, _, _), []).
ast_hijos(part(_, _, _, _, _), []).
ast_hijos(sub(_, Oracion, _), [Oracion]).
ast_hijos(ninguno, []).

% ast_nodos(+Nodo, ?Descendiente)
%   Recorrido recursivo en profundidad. La primera solución es el propio nodo.
ast_nodos(Nodo, Nodo).
ast_nodos(Nodo, Desc) :-
    ast_hijos(Nodo, Hijos),
    member(Hijo, Hijos),
    ast_nodos(Hijo, Desc).
