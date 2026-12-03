// Each language has its own pages (/, /uk/, /ru/). The visitor's choice is remembered;
// on a first visit to the English home page, a Ukrainian or Russian browser is taken to its language.
(function () {
  var langs = ['en', 'uk', 'ru'];
  function get() { try { return localStorage.getItem('lang'); } catch (e) { return null; } }
  function set(l) { try { localStorage.setItem('lang', l); } catch (e) {} }
  var here = document.documentElement.lang || 'en';
  var path = location.pathname;
  var isEnglishHome = here === 'en' && (path === '/' || /\/index\.html$/.test(path)) && !/\/(uk|ru)\//.test(path);
  if (isEnglishHome && location.protocol !== 'file:') {
    var wanted = get();
    if (!wanted) {
      var nav = (navigator.languages || [navigator.language || 'en']).map(function (l) { return l.slice(0, 2).toLowerCase(); });
      for (var i = 0; i < nav.length && !wanted; i++) if (langs.indexOf(nav[i]) >= 0) wanted = nav[i];
    }
    if (wanted && wanted !== 'en') { location.replace('/' + wanted + '/' + location.hash); return; }
  }
  document.addEventListener('DOMContentLoaded', function () {
    document.querySelectorAll('.langs a').forEach(function (a) {
      a.addEventListener('click', function () {
        set(a.dataset.lang);
        if (window.dataLayer) window.dataLayer.push({ event: 'language', language: a.dataset.lang });
      });
    });
  });
})();
