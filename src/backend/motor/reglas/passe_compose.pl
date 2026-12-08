:- module(passe_compose, [detectar_passe_compose/2]).

:- use_module('../../conocimiento/conjugaciones').
:- use_module('../../conocimiento/lexico').

% detectar_passe_compose(+AST, -Hallazgos)
% Hallazgos = [hallazgo(passe_compose, TokIni, TokFin, [Reemplazo])]
%
% Regla: en un verbo compuesto (auxiliar + participio) el auxiliar debe ser el
% que corresponde al verbo según su clase (être o avoir) y, con être, el
% participio concuerda con el sujeto en género y número.
%
% Alcance seguro: solo se revisan los verbos que exigen être. La dirección
% contraria (être + verbo de avoir, "je suis mangé") es ambigua con la pasiva y
% se deja fuera.
%
% Se pueden emitir dos hallazgos sobre la misma oración, con spans disjuntos:
% uno para el auxiliar y otro para el participio. El corrector los compone.
detectar_passe_compose(ninguno, []).
detectar_passe_compose(AST, Hallazgos) :-
    findall(H,
        ( oracion_compuesta(AST, SN, Aux, Part),
          hallazgos_verbo(SN, Aux, Part, Hs),
          member(H, Hs)
        ),
        Hallazgos).

% oracion_compuesta(+AST, -SN, -Aux, -Part)
% La matriz es la única oración que se revisa; las subordinadas las cubren sus
% propias reglas.
oracion_compuesta(oracion(SN, sv(verbo_compuesto(Aux, Part, _), _, _, _), _, _),
                  SN, Aux, Part).

% hallazgos_verbo(+SN, +Aux, +Part, -Hallazgos)
hallazgos_verbo(SN,
                aux(AuxF, _, _, _, span(IA, FA)),
                part(PartF, Lemma, _, _, span(IP, FP)),
                Hallazgos) :-
    auxiliar(Lemma, etre),
    SN = sn(Pron, NumS, PerS, span(IS, FS)),
    genero_pronombre(Pron, GenS),
    conj(etre, presente, indicativo, NumS, PerS, AuxOk),
    (   AuxF == AuxOk
    ->  HA = []
    ;   reemplazo_aux(Pron, span(IS, FS), span(IA, FA), AuxOk, Rep),
        HA = [hallazgo(passe_compose, IA, FA, Rep)]
    ),
    (   participio_ok(Lemma, PartF, GenS, NumS)
    ->  HP = []
    ;   participio_ok_forma(Lemma, GenS, NumS, PartOk),
        HP = [hallazgo(passe_compose, IP, FP, [PartOk])]
    ),
    append(HA, HP, Hallazgos),
    Hallazgos \== [].

% reemplazo_aux(+Pron, +SpanSujeto, +SpanAux, +AuxOk, -Reemplazo)
% Con "j'ai" el sujeto y el auxiliar comparten span porque el tokenizador deja
% el apóstrofo dentro del token. En ese caso hay que reemplazar "j'ai" por
% "je suis", no solo por "suis".
reemplazo_aux(Pron, span(I, F), span(I, F), AuxOk, [Pron, AuxOk]) :- !.
reemplazo_aux(_, _, _, AuxOk, [AuxOk]).

% participio_ok(+Lemma, +Forma, +Genero, +Numero)
% Con género desconocido (je/tu/nous/vous/on) se acepta cualquier género para
% ese número: "je suis allé" y "je suis allée" son ambos correctos.
participio_ok(Lemma, Forma, desconocido, Num) :-
    participio(Lemma, Forma, _, Num).
participio_ok(Lemma, Forma, Genero, Num) :-
    participio(Lemma, Forma, Genero, Num).

% participio_ok_forma(+Lemma, +Genero, +Numero, -Forma)
% Forma de reemplazo cuando la del texto no es válida. Sin género conocido se
% usa el masculino.
participio_ok_forma(Lemma, desconocido, Num, Forma) :-
    participio(Lemma, Forma, m, Num).
participio_ok_forma(Lemma, Genero, Num, Forma) :-
    participio(Lemma, Forma, Genero, Num).
