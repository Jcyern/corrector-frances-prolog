:- module(passe_compose, [detectar_passe_compose/2]).

:- use_module('../../conocimiento/conjugaciones').
:- use_module('../../conocimiento/lexico').

% detectar_passe_compose(+AST, -Hallazgos)
% Hallazgos = [hallazgo(passe_compose, TokIni, TokFin, [Reemplazo])]
%
% Regla: en un verbo compuesto (auxiliar + participio) el auxiliar debe ser el
% que corresponde al verbo según su clase (être o avoir) y concordar con el
% sujeto. Con être, además, el participio concuerda en género y número.
%
% La dirección être + verbo de avoir ("je suis mangé") es ambigua con la pasiva
% y no se toca: con avoir solo se corrige la persona del auxiliar cuando el
% token ya es una forma de avoir ("tu a mangé" -> "tu as mangé").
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
    auxiliar(Lemma, Tipo),
    SN = sn(Pron, NumS, PerS, span(IS, FS)),
    genero_pronombre(Pron, GenS),
    conj(Tipo, presente, indicativo, NumS, PerS, AuxOk),
    (   AuxF == AuxOk
    ->  HA = []
    ;   aux_seguro(Tipo, AuxF)
    ->  reemplazo_aux(Pron, span(IS, FS), span(IA, FA), AuxOk, Rep),
        HA = [hallazgo(passe_compose, IA, FA, Rep)]
    ;   HA = []
    ),
    (   Tipo == etre
    ->  (   participio_ok(Lemma, PartF, Pron, GenS, NumS)
        ->  HP = []
        ;   participio_ok_forma(Lemma, Pron, GenS, NumS, PartOk),
            HP = [hallazgo(passe_compose, IP, FP, [PartOk])]
        )
    ;   HP = []
    ),
    append(HA, HP, Hallazgos),
    Hallazgos \== [].

% aux_seguro(+Tipo, +FormaDelTexto)
% Con être cualquier forma distinta de la esperada es un error (auxiliar
% equivocado o persona equivocada). Con avoir solo se corrige la persona si el
% token es una forma de avoir: "tu a mangé" -> "tu as mangé". Si es una forma
% de être ("je suis mangé") puede ser pasiva y no se toca.
aux_seguro(etre, _).
aux_seguro(avoir, AuxF) :-
    forma_auxiliar(AuxF, avoir, _, _).

% reemplazo_aux(+Pron, +SpanSujeto, +SpanAux, +AuxOk, -Reemplazo)
% Con "j'ai" el sujeto y el auxiliar comparten span porque el tokenizador deja
% el apóstrofo dentro del token. En ese caso hay que reemplazar "j'ai" por
% "je suis", no solo por "suis".
reemplazo_aux(Pron, span(I, F), span(I2, F2), AuxOk, Reemplazo) :-
    (   I == I2, F == F2
    ->  Reemplazo = [Pron, AuxOk]
    ;   Reemplazo = [AuxOk]
    ).

% participio_ok(+Lemma, +Forma, +Pron, +Genero, +Numero)
% "vous" puede ser singular de cortesía o plural, y "on" puede referirse a
% "nosotros": en ambos se acepta cualquier forma del participio.
% Con género desconocido (je/tu/nous) se acepta cualquier género para ese
% número: "je suis allé" y "je suis allée" son ambos correctos.
participio_ok(Lemma, Forma, vous, _, _) :-
    participio(Lemma, Forma, _, _).
participio_ok(Lemma, Forma, on, _, _) :-
    participio(Lemma, Forma, _, _).
participio_ok(Lemma, Forma, _, desconocido, Num) :-
    participio(Lemma, Forma, _, Num).
participio_ok(Lemma, Forma, _, Genero, Num) :-
    participio(Lemma, Forma, Genero, Num).

% participio_ok_forma(+Lemma, +Pron, +Genero, +Numero, -Forma)
% Forma de reemplazo cuando la del texto no es válida. Sin género conocido se
% usa el masculino; "vous" y "on" no llegan aquí porque aceptan cualquier forma.
participio_ok_forma(Lemma, vous, _, _, Forma) :-
    participio(Lemma, Forma, m, pl).
participio_ok_forma(Lemma, on, _, _, Forma) :-
    participio(Lemma, Forma, m, sg).
participio_ok_forma(Lemma, _, desconocido, Num, Forma) :-
    participio(Lemma, Forma, m, Num).
participio_ok_forma(Lemma, _, Genero, Num, Forma) :-
    participio(Lemma, Forma, Genero, Num).
