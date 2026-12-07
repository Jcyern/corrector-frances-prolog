:- module(subjuntivo, [detectar_subjuntivo/2]).

:- use_module('../../conocimiento/conjugaciones').

% detectar_subjuntivo(+AST, -Hallazgos)
% Hallazgos = [hallazgo(subjuntivo, TokIni, TokFin, [FormaSubjuntiva])]
%
% Regla: tras una matriz "il faut que" el verbo subordinado debe ir en
% subjuntivo. Si el verbo ya está en subjuntivo, no se emite hallazgo.
% El reemplazo es siempre de un solo token para que el corrector lo componga
% sin cambios.
detectar_subjuntivo(ninguno, []).
detectar_subjuntivo(AST, Hallazgos) :-
    findall(hallazgo(subjuntivo, I, F, [Subj]),
        ( sub_que(AST, sub(que, Oracion, _)),
          oracion_verbo(Oracion,
                        verbo(Forma, Lemma, _, indicativo, Num, Per, span(I, F))),
          conj(Lemma, presente, indicativo, Num, Per, Forma),   % es indicativo
          conj(Lemma, presente, subjuntivo, Num, Per, Subj),    % hay subjuntivo
          Subj \== Forma
        ),
        Hallazgos).

% sub_que(+AST, -Sub)
% La subordinada debe colgar de una matriz con "falloir" ("il faut que ..."),
% que es el alcance de esta fase. Así no se marcan, por ejemplo, "je pense
% que tu vienes", donde el indicativo es correcto.
sub_que(oracion(_, sv(verbo(_, Lemma, _, _, _, _, _), _, _, _),
                sub(que, Oracion, _), _),
        sub(que, Oracion, _)) :-
    Lemma == falloir.

% oracion_verbo(+Oracion, -Verbo): verbo principal de una oración simple.
oracion_verbo(oracion(_, sv(Verbo, _, _, _), _, _), Verbo).
