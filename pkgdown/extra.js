document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('.table-responsive').forEach(function (table) {
    table.tabIndex = 0;
    table.setAttribute('role', 'region');
    table.setAttribute('aria-label', 'Data table; scroll horizontally for more columns');
  });
  document.querySelectorAll('[data-gait-animation]').forEach(function (button) {
    var figure = document.getElementById(button.getAttribute('aria-controls'));
    button.addEventListener('click', function () {
      var playing = button.getAttribute('aria-pressed') === 'true';
      figure.src = playing ? button.dataset.poster : button.dataset.gaitAnimation;
      button.setAttribute('aria-pressed', String(!playing));
      button.textContent = playing ? 'Play animation' : 'Stop animation';
    });
  });
});
