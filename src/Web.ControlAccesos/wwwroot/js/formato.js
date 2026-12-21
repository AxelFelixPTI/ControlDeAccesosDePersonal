// Vista imprimible de los formatos G-FSCA-009 y G-FSCA-010: solo el botón de imprimir (la página no usa scripts en línea).
(function () {
    var b = document.getElementById('f-imprimir');
    if (b) b.addEventListener('click', function () { window.print(); });
})();
