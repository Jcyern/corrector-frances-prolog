(function () {
  "use strict";

  var textarea = document.querySelector("textarea");
  if (textarea) {
    var grow = function () {
      textarea.style.height = "auto";
      textarea.style.height = Math.max(110, textarea.scrollHeight) + "px";
    };
    textarea.addEventListener("input", grow);
    grow();
  }

  var form = document.querySelector("form");
  if (form) {
    form.addEventListener("submit", function () {
      var btn = form.querySelector('button[type="submit"]');
      if (btn) {
        btn.classList.add("is-loading");
        btn.textContent = "Analizando…";
        btn.disabled = true;
      }
    });
  }

  // Al volver atrás (bfcache) el botón puede quedar deshabilitado.
  window.addEventListener("pageshow", function () {
    var btn = document.querySelector('form button[type="submit"]');
    if (btn) {
      btn.classList.remove("is-loading");
      btn.textContent = "Analizar";
      btn.disabled = false;
    }
  });
})();
