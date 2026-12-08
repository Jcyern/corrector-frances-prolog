# Corrector de francés para hispanohablantes (Prolog)

Sistema experto en **SWI-Prolog** que detecta y corrige errores típicos que
cometen los estudiantes hispanohablantes al escribir en francés. Es el
proyecto de la asignatura **Programación Declarativa**.

El motor analiza la oración, la convierte en un AST con posiciones (spans) y
aplica reglas declarativas. Para cada error devuelve un **diagnóstico**
(tipo, explicación, regla y ejercicio) y, además, la **oración corregida**.

**Errores que reconoce:**

| Tipo | Ejemplo | Corrección |
|---|---|---|
| `edad` | `je suis 25 ans` | `j'ai 25 ans` |
| `elision` | `le enfant` | `l'enfant` |
| `concordancia_sv` | `tu est` | `tu es` |
| `subjuntivo` | `il faut que tu viens` | `il faut que tu viennes` |
| `passe_compose` | `il a allé` | `il est allé` |

El mismo motor se expone en dos interfaces: una **CLI** y una **web** en
`http://localhost:8080`, con catálogo de errores y página de pruebas de
aceptación (`/pruebas`).

## Requisitos

- [SWI-Prolog](https://www.swi-prolog.org/) (probado con 9.0.4)

## Estructura

```
src/
  backend/            # Lógica del sistema experto (sin presentación)
    api.pl            # orquestador puro (diagnosticar/2)
    texto/
      tokenizar.pl    # oración -> lista de tokens
    gramatica/
      gramatica.pl    # parser DCG permisivo (parsear/2) -> AST con spans
      ast_gram.pl     # tabla de nodos: spans y recorrido del AST
    motor/
      detector.pl     # motor de detección (detectar/2)
      reglas/
        elision.pl         # regla de elisión (tokens)
        subjuntivo.pl      # regla de subjuntivo (AST)
        concordancia_sv.pl # regla de concordancia sujeto-verbo (AST)
        passe_compose.pl   # regla de passé composé (AST)
    correccion/
      corrector.pl    # corrección de la oración (corregir_texto/2)
    conocimiento/
      errores.pl      # base de conocimiento (error_info/5)
      ejercicios.pl   # generación de ejercicios (generar_ejercicio/2)
      lexico.pl       # pronombres sujeto (pronombre/3) y género
      conjugaciones.pl # conjugaciones, auxiliares y participios
      pruebas.pl      # corpus de pruebas manuales (página /pruebas)
  frontend/           # Interfaces de usuario (I/O)
    cli.pl            # interfaz de línea de comandos (run/0, demo/0)
    web.pl            # servidor HTTP (servidor/0)
    assets/           # CSS y JS de la interfaz web
  main.pl             # punto de entrada: main/0 (CLI), serve/0 (web)
test/
  run_tests.pl        # pruebas unitarias (plunit)
```

La separación es estricta: `backend/` no hace I/O de presentación; `frontend/`
solo formatea/recibe datos y delega en `backend/api.pl`.

## Ejecución

Interfaz CLI:

```bash
swipl -s src/main.pl -g main -t halt
```

Demo no interactiva:

```bash
swipl -s src/main.pl -g cli:demo -t halt
```

En el menú interactivo (`-g main`), la opción `3` muestra el catálogo de
errores detectables.

### Interfaz web (visual)

1. Desde la **raíz del proyecto**, levanta el servidor:

   ```bash
   swipl -s src/main.pl -g serve -t halt
   ```

   Debe mostrar: `Servidor iniciado en http://localhost:8080`.
   La terminal queda ocupada sirviendo (para detenerlo: `Ctrl+C`).

2. Abre el navegador en:

   ```
   http://localhost:8080
   ```

3. Escribe una oración en el formulario y pulsa **Analizar**. Ejemplos:

   | Oración | Resultado esperado |
   |---|---|
   | `je suis 25 ans` | Detecta error `edad` y corrige a `j'ai 25 ans` |
   | `tu es 30 ans` | Detecta error `edad` y corrige a `tu as 30 ans` |
   | `tu est` | Detecta `concordancia_sv` y corrige a `tu es` |
   | `ils parle` | Detecta `concordancia_sv` y corrige a `ils parlent` |
   | `je est` | Corrige a `je suis` (la elisión no tapa la concordancia) |
   | `je a allé` | Detecta solo `passe_compose` (la elisión cede) y corrige a `je suis allé` |
   | `tu est 25 ans` | Corrige a `tu as 25 ans` (errores encadenados) |
   | `il faut que tu viens` | Detecta `subjuntivo` y corrige a `il faut que tu viennes` |
   | `il a allé` | Detecta `passe_compose` y corrige a `il est allé` |
   | `elle a allé` | Detecta `passe_compose` y corrige a `elle est allée` |
   | `j'ai allé` | Detecta `passe_compose` y corrige a `je suis allé` |
   | `tu a mangé` | Detecta `passe_compose` y corrige a `tu as mangé` |
   | `vous êtes allé` | "No se detectaron errores" (cortesía singular) |
   | `j'ai 25 ans` | "No se detectaron errores de francés" |

   El catálogo de errores que reconoce el motor está en:

   ```
   http://localhost:8080/errores
   ```

   Se genera desde `errores.pl`, así que se actualiza solo al añadir errores
   nuevos a la base de conocimiento.

4. Alternativa sin navegador (en otra terminal):

   ```bash
   curl -s http://localhost:8080/ | head -c 300
   curl -s -X POST --data-urlencode 'texto=je suis 25 ans' http://localhost:8080/analizar
   ```

> El servidor escucha solo en localhost (`127.0.0.1:8080`). Si el puerto está
> ocupado, cámbialo en `servidor/0` de `src/frontend/web.pl`
> (`http_server(http_dispatch, [port('127.0.0.1':8080)])`).

### Pruebas manuales desde el navegador

Con el servidor levantado, abre:

```
http://localhost:8080/pruebas
```

Es una página de aceptación pensada para quien no domina el francés: muestra
cada oración de prueba, el resultado esperado y el resultado real, y marca
✅/❌. También tiene casillas para ir revisando a mano. Si alguna fila sale ❌,
es un fallo real del motor o del corpus (no de la vista).

El corpus vive en `src/backend/conocimiento/pruebas.pl` y es el mismo que usan
los tests, así que la página y `run_tests.pl` no pueden contradecirse.

### Ejecutar pruebas unitarias

```bash
swipl -s test/run_tests.pl -g run_tests -t halt
```

Consultas rápidas desde la consola:

```prolog
?- [src/main].
?- api:diagnosticar('je suis 25 ans', R).
?- detector:detectar('je suis 25 ans', E).
?- corrector:corregir_texto('Je suis 25 ans.', C).   % C = "J'ai 25 ans."
```

## Licencia

MIT
