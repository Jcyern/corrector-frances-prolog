:- module(web, [servidor/0]).

% Interfaz web para el Sistema Experto en Francés.
% Servidor HTTP que recibe una oración y muestra diagnóstico + corrección + ejercicio.

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_parameters)).
:- use_module(library(http/http_files)).
:- use_module(library(http/html_write)).
:- use_module('../backend/api.pl').

:- http_handler(root(.), pagina_inicial, []).
:- http_handler(root(analizar), pagina_resultado, [method(post)]).

% Sirve los estáticos (CSS/JS) desde src/frontend/assets.
:- prolog_load_context(directory, WebDir),
   atomic_list_concat([WebDir, assets], '/', AssetsDir),
   http_handler('/assets/', http_reply_from_files(AssetsDir, []), [prefix]).

servidor :-
    http_server(http_dispatch, [port(8080)]),
    format('Servidor iniciado en http://localhost:8080~n'),
    thread_get_message(_).

% --- Cabecera HTML compartida ---
cabecera_sitio -->
    html(header(class('site-header'),
      [ h1(class('site-title'), 'Detector de errores del francés'),
        p(class('site-subtitle'), 'Diagnóstico, corrección y práctica de errores típicos')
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

% --- Ruta: Procesar análisis y mostrar resultados ---
pagina_resultado(Request) :-
    http_parameters(Request, [ texto(Texto, [default('')]) ]),
    api:diagnosticar(Texto, Resultado),
    length(Resultado, N),
    (   N =:= 0 ->
        Titulo = 'Sin errores detectados'
    ;   format(atom(Titulo), 'Se encontraron ~w error(es)', [N])
    ),
    reply_html_page(
        [ title('Resultado - Francés'),
          meta([name('viewport'), content('width=device-width, initial-scale=1')]),
          link([rel(stylesheet), href('/assets/style.css')])
        ],
        [ div(class('page'),
            [ \cabecera_sitio,
              main(class('content'),
                [ section(class('card'), \formulario(Texto)),
                  section(class('results'),
                    [ h2(class('results-title'), Titulo),
                      p(class('analyzed'), ['Oración analizada: ', em(Texto)]),
                      \resultados(Resultado)
                    ])
                ]),
              \pie_sitio
            ]),
          script([src('/assets/app.js')], '')
        ]).

% --- Renderizado de resultados (DCG sobre html_write) ---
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
    resultados_resto(Resto).

resultados_resto([]) --> [].
resultados_resto([Diagnostico|Resto]) -->
    resultado_item(Diagnostico),
    resultados_resto(Resto).

resultado_item(diagnostico(Tipo, _Pos, Desc, Regla, Corregida, Ejercicio)) -->
    { atomic_list_concat(['Error detectado: ', Tipo], Titulo) },
    html(div(class('result result--error'),
      [ div(class('result__head'),
          [ span(class('badge'), Tipo),
            h3(class('result__title'), Titulo)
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
            p(class('result__correction'), Corregida)
          ]),
        div(class('result__section'),
          [ h4(class('result__label'), 'Ejercicio'),
            p(class('result__exercise'), Ejercicio)
          ])
      ])).
