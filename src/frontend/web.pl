:- module(web, [servidor/0]).

% Interfaz web para el Sistema Experto en Francés.
% Servidor HTTP que recibe una oración y muestra diagnóstico + corrección + ejercicio.

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/http_files)).
:- use_module(library(http/html_write)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module('../backend/api.pl').
:- use_module('../backend/conocimiento/errores.pl').
:- use_module('../backend/conocimiento/pruebas.pl').

:- http_handler(root(.), pagina_inicial, []).
:- http_handler(root(analizar), pagina_resultado, [method(post)]).
:- http_handler(root(errores), pagina_errores, []).
:- http_handler(root(pruebas), pagina_pruebas, []).

% Sirve los estáticos (CSS/JS) desde src/frontend/assets.
:- prolog_load_context(directory, WebDir),
   atomic_list_concat([WebDir, assets], '/', AssetsDir),
   http_handler('/assets/', http_reply_from_files(AssetsDir, []), [prefix]).

servidor :-
    % Solo accesible desde la máquina local: port(Dirección:Puerto).
    http_server(http_dispatch, [port('127.0.0.1':8080)]),
    format('Servidor iniciado en http://localhost:8080~n'),
    thread_get_message(_).

% --- Cabecera HTML compartida ---
cabecera_sitio -->
    html(header(class('site-header'),
      [ h1(class('site-title'), 'Detector de errores del francés'),
        p(class('site-subtitle'), 'Diagnóstico, corrección y práctica de errores típicos'),
        nav(class('site-nav'),
          [ a([href('/'), class('site-nav__link')], 'Analizar'),
            a([href('/errores'), class('site-nav__link')], 'Errores detectables'),
            a([href('/pruebas'), class('site-nav__link')], 'Pruebas')
          ])
      ])).

pie_sitio -->
    html(footer(class('site-footer'), 'Sistema experto · Programación Declarativa')).

formulario(Texto) -->
    html(form([method(post), action('/analizar')],
      [ div(class('field'),
          [ label([for(texto)], 'Oración en francés'),
            textarea([id(texto), name(texto), rows(3), class('input'),
                      placeholder('Ej.: je suis 25 ans')], Texto)
          ]),
        div(class('form-actions'),
          [ button([type(submit), class('btn')], 'Analizar')
          ])
      ])).

% --- Ruta: Página inicial con formulario ---
pagina_inicial(_Request) :-
    reply_html_page(
        [ title('Sistema Experto - Francés'),
          meta([name('viewport'), content('width=device-width, initial-scale=1')]),
          link([rel(stylesheet), href('/assets/style.css')])
        ],
        [ div(class('page'),
            [ \cabecera_sitio,
              main(class('content'),
                [ section(class('card'), \formulario(''))
                ]),
              \pie_sitio
            ]),
          script([src('/assets/app.js')], '')
        ]).

% --- Ruta: catálogo de errores detectables ---
pagina_errores(_Request) :-
    reply_html_page(
        [ title('Errores detectables - Francés'),
          meta([name('viewport'), content('width=device-width, initial-scale=1')]),
          link([rel(stylesheet), href('/assets/style.css')])
        ],
        [ div(class('page'),
            [ \cabecera_sitio,
              main(class('content'),
                [ section(class('card'),
                    [ h2(class('catalog-title'), 'Errores que detecta el sistema'),
                      p(class('catalog-intro'),
                        'Actualmente el motor reconoce estos errores. El catálogo se genera a partir de la base de conocimiento, así que crece con ella.'),
                      \catalogo_errores
                    ]),
                  p(class('catalog-note'),
                    'El subjuntivo se comprueba tras "il faut que" y con las formas verbales del léxico actual.'),
                  p(class('back-link'), a(href('/'), '← Volver al analizador'))
                ]),
              \pie_sitio
            ]),
          script([src('/assets/app.js')], '')
        ]).

% --- Ruta: pruebas manuales de aceptación ---
% Cada fila compara el resultado esperado (corpus pruebas.pl) con el que
% produce el motor. Así la revisión no depende de saber francés.
pagina_pruebas(_Request) :-
    reply_html_page(
        [ title('Pruebas manuales - Francés'),
          meta([name('viewport'), content('width=device-width, initial-scale=1')]),
          link([rel(stylesheet), href('/assets/style.css')])
        ],
        [ div(class('page'),
            [ \cabecera_sitio,
              main(class('content'),
                [ section(class('card'),
                    [ h2(class('catalog-title'), 'Pruebas manuales de la interfaz'),
                      p(class('catalog-intro'),
                        'Cada fila compara el resultado esperado con el que produce el motor. No hace falta saber francés: basta con que el estado sea ✅.'),
                      \resumen_pruebas,
                      \pruebas_manuales
                    ]),
                  p(class('catalog-note'),
                    'Las casillas son para revisar a mano; el ✅/❌ lo calcula la propia aplicación.'),
                  p(class('back-link'), a(href('/'), '← Volver al analizador'))
                ]),
              \pie_sitio
            ]),
          script([src('/assets/app.js')], '')
        ]).

% --- Catálogo de errores (DCG sobre html_write) ---
catalogo_errores -->
    { findall(Tipo, errores:error_info(Tipo, _, _, _, _), Tipos) },
    catalogo_items(Tipos).

catalogo_items([]) --> [].
catalogo_items([Tipo|Resto]) -->
    error_card(Tipo),
    catalogo_items(Resto).

error_card(Tipo) -->
    { errores:error_descripcion(Tipo, Desc),
      errores:error_titulo(Tipo, Titulo),
      errores:error_ejemplo(Tipo, Mal, Bien),
      errores:error_info(Tipo, _, Regla, _, _)
    },
    html(article(class('error-card'),
      [ h3(class('error-card__title'), Titulo),
        p(class('error-card__desc'), Desc),
        p(class('error-card__example'),
          [ span(class('example example--bad'), Mal),
            span(class('example__arrow'), '→'),
            span(class('example example--good'), Bien)
          ]),
        p(class('error-card__rule'), Regla)
      ])).

% --- Ruta: Procesar análisis y mostrar resultados ---
pagina_resultado(Request) :-
    http_parameters(Request, [ texto(Texto, [default('')]) ]),
    api:diagnosticar(Texto, resultado(Diagnosticos, Corregida)),
    length(Diagnosticos, N),
    (   N =:= 0 ->
        Titulo = 'Sin errores detectados'
    ;   format(atom(Titulo), 'Se encontraron ~w error(es)', [N])
    ),
    texto_string(Texto, TextoS),
    resaltar(TextoS, Diagnosticos, Fragmentos),
    frags_terms(Fragmentos, Terminos),
    reply_html_page(
        [ title('Resultado - Francés'),
          meta([name('viewport'), content('width=device-width, initial-scale=1')]),
          link([rel(stylesheet), href('/assets/style.css')])
        ],
        [ div(class('page'),
            [ \cabecera_sitio,
              main(class('content'),
                [ section(class('card'), \formulario(TextoS)),
                  section(class('results'),
                    [ h2(class('results-title'), Titulo),
                      p(class('analyzed'), ['Oración analizada: '|Terminos]),
                      p(class('corrected'),
                        ['Oración corregida: ', strong(Corregida)]),
                      \resultados(Diagnosticos)
                    ])
                ]),
              \pie_sitio
            ]),
          script([src('/assets/app.js')], '')
        ]).

% --- Renderizado de resultados (DCG sobre html_write) ---
% El bloque "sin errores" solo se emite cuando la lista está vacía. La
% recursión usa resultados_items//1 para no pintarlo después de cada error.
resultados([]) -->
    html(div(class('result result--ok'),
      [ div(class('result__icon'), '✅'),
        div(class('result__body'),
          [ p(class('result__title'), '¡Bien! No se detectaron errores de francés.'),
            p(class('result__muted'), 'Tu oración parece correcta según las reglas implementadas.')
          ])
      ])).
resultados([Diagnostico|Resto]) -->
    resultado_item(Diagnostico),
    resultados_items(Resto).

resultados_items([]) --> [].
resultados_items([Diagnostico|Resto]) -->
    resultado_item(Diagnostico),
    resultados_items(Resto).

resultado_item(diagnostico(Tipo, _Span, Desc, Regla, Correccion, Ejercicio)) -->
    { atomic_list_concat(['Error detectado: ', Tipo], Titulo) },
    html(div(class('result result--error'),
      [ div(class('result__head'),
          [ h3(class('result__title'), Titulo)
          ]),
        div(class('result__section'),
          [ h4(class('result__label'), 'Por qué'),
            p(Desc)
          ]),
        div(class('result__section'),
          [ h4(class('result__label'), 'Regla'),
            p(Regla)
          ]),
        div(class('result__section'),
          [ h4(class('result__label'), 'Corrección'),
            p(class('result__correction'), Correccion)
          ]),
        div(class('result__section'),
          [ h4(class('result__label'), 'Ejercicio'),
            p(class('result__exercise'), Ejercicio)
          ])
      ])).

% --- Resaltado del error en la oración original ---

texto_string(T, S) :- string(T), !, S = T.
texto_string(T, S) :- atom(T), !, atom_string(T, S).
texto_string(T, S) :- number(T), !, number_string(T, S).

% resaltar(+Texto, +Diagnosticos, -Fragmentos)
% Fragmentos = [texto(Str) | marcado(Str)]
resaltar(Texto, Diagnosticos, Fragmentos) :-
    findall(CI-CF,
        member(diagnostico(_, span(_, _, CI, CF), _, _, _, _), Diagnosticos),
        Rangos0),
    merge_rangos(Rangos0, Rangos),
    string_chars(Texto, Chars),
    trocear(Chars, 0, Rangos, Fragmentos).

% Fusiona rangos que se solapan o tocan para no producir marcas partidas.
merge_rangos(Rs, Merged) :-
    msort(Rs, Sorted),
    fusionar(Sorted, Merged).

fusionar([], []).
fusionar([R|Rs], Merged) :- fusionar_cola(R, Rs, Merged).

fusionar_cola(R, [], [R]).
fusionar_cola(CI-CF, [CI2-CF2|Rs], Merged) :-
    (   CI2 =< CF
    ->  CFn is max(CF, CF2),
        fusionar_cola(CI-CFn, Rs, Merged)
    ;   Merged = [CI-CF|Ms],
        fusionar_cola(CI2-CF2, Rs, Ms)
    ).

trocear(Chars, _, [], Fragmentos) :-
    (   Chars == []
    ->  Fragmentos = []
    ;   string_chars(S, Chars),
        Fragmentos = [texto(S)]
    ).
trocear(Chars, Pos, [CI-CF|Rangos], Fragmentos) :-
    LargoAntes is CI - Pos,
    LargoAntes >= 0,
    length(Antes, LargoAntes),
    append(Antes, Resto, Chars),
    LargoErr is CF - CI,
    length(Err, LargoErr),
    append(Err, Despues, Resto),
    string_chars(SAntes, Antes),
    string_chars(SErr, Err),
    PosFin is CF,
    trocear(Despues, PosFin, Rangos, FragsResto),
    (   Antes == []
    ->  Fragmentos = [marcado(SErr)|FragsResto]
    ;   Fragmentos = [texto(SAntes), marcado(SErr)|FragsResto]
    ).

frags_terms([], []).
frags_terms([texto(S)|Fs], [S|Ts]) :- frags_terms(Fs, Ts).
frags_terms([marcado(S)|Fs], [mark(class('hl'), S)|Ts]) :- frags_terms(Fs, Ts).

% --- Pruebas manuales (DCG sobre html_write) ---

% resumen_pruebas//0: cuántos casos coinciden con el resultado esperado.
resumen_pruebas -->
    { findall(_, pruebas:caso(_, _, _, _, _), Todos),
      length(Todos, Total),
      findall(_, ( pruebas:caso(_, E, N, T, C),
                   coincide_prueba(E, N, T, C) ),
              Correctos),
      length(Correctos, Ok),
      (   Ok =:= Total
      ->  Clase = 'test-summary test-summary--ok'
      ;   Clase = 'test-summary test-summary--fail'
      )
    },
    html(p(class(Clase),
        [ 'Casos correctos: ', strong(Ok), ' / ', Total ])).

% pruebas_manuales//0: recorre los grupos en el orden declarado.
pruebas_manuales -->
    { findall(G, pruebas:grupo(G, _), Grupos) },
    pruebas_grupos(Grupos).

pruebas_grupos([]) --> [].
pruebas_grupos([Grupo|Resto]) -->
    { pruebas:grupo(Grupo, Titulo) },
    html(h2(class('test-group'), Titulo)),
    tabla_grupo(Grupo),
    nota_de_grupo(Grupo),
    pruebas_grupos(Resto).

nota_de_grupo(Grupo) -->
    (   { pruebas:nota_grupo(Grupo, Nota) }
    ->  html(p(class('catalog-note'), Nota))
    ;   []
    ).

tabla_grupo(Grupo) -->
    { findall(c(E, N, T, C), pruebas:caso(Grupo, E, N, T, C), Casos),
      maplist(fila_prueba, Casos, Filas)
    },
    html(div(class('test-table-wrap'),
        table(class('test-table'),
            [ thead(tr([ th('Entrada'), th('N'), th('Tipo'),
                         th('Corregida esperada'), th('Estado'), th('¿OK?') ])),
              tbody(Filas)
            ]))).

% fila_prueba(+Caso, -TerminoHTML)
fila_prueba(c(Entrada, N, Tipos, Corregida),
            tr([ td(code(Entrada)),
                 td(N),
                 td(TiposTexto),
                 td(code(Corregida)),
                 td(class(Clase), [Simbolo|Detalle]),
                 td(class('test-check'), input([type(checkbox)]))
               ])) :-
    tipos_texto(Tipos, TiposTexto),
    estado_prueba(Entrada, N, Tipos, Corregida, Simbolo, Clase, Detalle).

% estado_prueba(+Entrada, +N, +Tipos, +Corregida, -Simbolo, -Clase, -Detalle)
estado_prueba(Entrada, N, Tipos, Corregida, Simbolo, Clase, Detalle) :-
    (   coincide_prueba(Entrada, N, Tipos, Corregida)
    ->  Simbolo = '✅',
        Clase = 'test-status test-status--ok',
        Detalle = []
    ;   Simbolo = '❌',
        Clase = 'test-status test-status--fail',
        detalle_actual(Entrada, Detalle)
    ).

detalle_actual(Entrada, [span(class('test-detail'), Texto)]) :-
    resultado_real(Entrada, N, Tipos, Corregida),
    tipos_texto(Tipos, TiposTexto),
    format(atom(Texto), 'Actual: ~w error(es) [~w] → ~w',
           [N, TiposTexto, Corregida]).

% coincide_prueba(+Entrada, +N, +Tipos, +Corregida)
coincide_prueba(Entrada, N, Tipos, Corregida) :-
    resultado_real(Entrada, NReal, TiposReal, CorregidaReal),
    NReal =:= N,
    msort(TiposReal, A),
    msort(Tipos, B),
    A == B,
    CorregidaReal == Corregida.

% resultado_real(+Entrada, -N, -Tipos, -Corregida)
resultado_real(Entrada, N, Tipos, Corregida) :-
    api:diagnosticar(Entrada, resultado(Diagnosticos, Corregida)),
    length(Diagnosticos, N),
    findall(Tipo,
        member(diagnostico(Tipo, _, _, _, _, _), Diagnosticos),
        Tipos).

tipos_texto([], '—').
tipos_texto(Tipos, Texto) :-
    Tipos \== [],
    atomic_list_concat(Tipos, ', ', Texto).
