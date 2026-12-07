# Proyecto Prolog

Sistema experto en SWI-Prolog que diagnostica y corrige errores típicos del
francés en estudiantes hispanohablantes, para la asignatura de Programación
Declarativa.

## Requisitos

- [SWI-Prolog](https://www.swi-prolog.org/) (probado con 9.0.4)

## Estructura

```
src/
  backend/            # Lógica del sistema experto (sin presentación)
    api.pl            # orquestador puro (diagnosticar/2)
    texto/
      tokenizar.pl    # oración -> lista de tokens
    motor/
      detector.pl     # motor de detección (detectar/2)
      reglas/
        elision.pl    # regla de elisión
    correccion/
      corrector.pl    # corrección de la oración (corregir_texto/2)
    conocimiento/
      errores.pl      # base de conocimiento (error_info/5)
      ejercicios.pl   # generación de ejercicios (generar_ejercicio/2)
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
   | `j'ai 25 ans` | "No se detectaron errores de francés" |

4. Alternativa sin navegador (en otra terminal):

   ```bash
   curl -s http://localhost:8080/ | head -c 300
   curl -s -X POST --data-urlencode 'texto=je suis 25 ans' http://localhost:8080/analizar
   ```

> El servidor escucha solo en localhost (`127.0.0.1:8080`). Si el puerto está
> ocupado, cámbialo en `servidor/0` de `src/frontend/web.pl`
> (`http_server(http_dispatch, [port('127.0.0.1':8080)])`).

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
