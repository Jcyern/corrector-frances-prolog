:- module(concordancia_sv, [detectar_concordancia_sv/2]).

:- use_module('../../conocimiento/conjugaciones').

% detectar_concordancia_sv(+AST, -Hallazgos)
% Hallazgos = [hallazgo(concordancia_sv, TokIni, TokFin, [FormaCorrecta])]
%
% Regla: el verbo debe concordar con el sujeto en número y persona. Se asume
% que el sujeto es correcto y se corrige el verbo.
%
% No se comparan directamente los rasgos del verbo con los del sujeto: hay
% formas ambiguas ("parle" vale para 1sg y 3sg). En su lugar se comprueba si
% la forma es válida para el sujeto. Si lo es, no hay error; si no, se busca
% la forma correcta en conj/6.
detectar_concordancia_sv(ninguno, []).
detectar_concordancia_sv(AST, Hallazgos) :-
    findall(hallazgo(concordancia_sv, I, F, [Correcta]),
        ( clausulas(AST, Clausulas),
          member((SN, SV), Clausulas),
          SN = sn(_, NumS, PerS, _),
          SV = sv(Verbo, _, _, _),
          Verbo = verbo(Forma, Lemma, T, M, _, _, span(I, F)),
          \+ conj(Lemma, T, M, NumS, PerS, Forma),
          conj(Lemma, T, M, NumS, PerS, Correcta),
          Correcta \== Forma
        ),
        Hallazgos).

% clausulas(+AST, -Clausulas): oraciones a revisar.
% La matriz siempre se revisa. La subordinada de "il faut que" se deja a la
% regla de subjuntivo, para no emitir dos hallazgos sobre el mismo verbo.
clausulas(oracion(SN, SV, Sub, _), [(SN, SV)|Resto]) :-
    (   Sub = sub(que, Oracion, _)
    ->  (   matriz_falloir(SV)
        ->  Resto = []
        ;   Resto = [Oracion]
        )
    ;   Resto = []
    ).

matriz_falloir(sv(verbo(_, falloir, _, _, _, _, _), _, _, _)).
