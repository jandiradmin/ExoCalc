#!/usr/bin/env python3
"""Builds the exocalc.top site into docs/ (same scheme as exocommander.top).

site/index.html holds all three languages side by side (elements marked data-l="en|ru|uk").
Each language gets its own static page: docs/index.html (English), docs/ru/, docs/uk/.
docs/style.css, docs/site.js and docs/media/ are edited directly in docs/.

Run from the project folder:  python3 site/build.py
"""
import html
import json
import os
import re
from datetime import date
from html.parser import HTMLParser

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = os.path.join(ROOT, 'site')
OUT = os.path.join(ROOT, 'docs')
DOMAIN = 'https://exocalc.top'
LANGS = ['en', 'uk', 'ru']
LABEL = {'en': 'EN', 'uk': 'UA', 'ru': 'RU'}
OG_LOCALE = {'en': 'en_US', 'ru': 'ru_RU', 'uk': 'uk_UA'}

SEO = {
    'en': ('ExoCalc — notepad calculator for Mac and Windows with currencies, crypto and units',
           'ExoCalc is a free notepad calculator for macOS and Windows: type calculations line by line in plain words '
           'and see results on the right. Currency and crypto conversion, the NBU hryvnia rate, unit conversion, '
           'percentages, time and dates, variables and totals. A Soulver and Numi alternative.',
           'notepad calculator, calculator for Mac, text calculator, natural language calculator, currency converter Mac, '
           'unit converter, crypto calculator, Soulver alternative, Numi alternative, calculator for Windows'),
    'ru': ('ExoCalc — калькулятор-блокнот для Mac и Windows: валюты, крипта, единицы',
           'ExoCalc — бесплатный калькулятор-блокнот для macOS и Windows: пишите вычисления строками обычными словами, '
           'результат справа. Конвертер валют и криптовалют, курс гривны НБУ, единицы измерения, проценты, время и даты, '
           'переменные и итоги. Аналог Soulver и Numi.',
           'калькулятор-блокнот, калькулятор для Mac, текстовый калькулятор, конвертер валют Mac, конвертер единиц, '
           'калькулятор криптовалют, курс НБУ калькулятор, аналог Soulver, аналог Numi, калькулятор для Windows'),
    'uk': ('ExoCalc — калькулятор-блокнот для Mac і Windows: валюти, крипта, одиниці',
           'ExoCalc — безкоштовний калькулятор-блокнот для macOS і Windows: пишіть обчислення рядками звичайними словами, '
           'результат праворуч. Конвертер валют і криптовалют, курс гривні НБУ, одиниці виміру, відсотки, час і дати, '
           'змінні й підсумки. Аналог Soulver і Numi.',
           'калькулятор-блокнот, калькулятор для Mac, текстовий калькулятор, конвертер валют Mac, конвертер одиниць, '
           'калькулятор криптовалют, курс НБУ калькулятор, аналог Soulver, аналог Numi, калькулятор для Windows'),
}

VOID = {'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'source', 'track', 'wbr'}


class LanguageFilter(HTMLParser):
    """Copies the page as written, leaving out elements marked for another language."""

    def __init__(self, lang):
        super().__init__(convert_charrefs=False)
        self.lang, self.out, self.skip, self.stack = lang, [], 0, []

    def emit(self, text):
        if not self.skip:
            self.out.append(text)

    def handle_starttag(self, tag, attrs):
        other = dict(attrs).get('data-l') not in (None, self.lang)
        text = self.get_starttag_text()
        if tag in VOID:
            if not other:
                self.emit(text)
            return
        self.stack.append(other)
        if other:
            self.skip += 1
        else:
            self.emit(text)

    def handle_startendtag(self, tag, attrs):
        if dict(attrs).get('data-l') in (None, self.lang):
            self.emit(self.get_starttag_text())

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        other = self.stack.pop() if self.stack else False
        if other:
            self.skip -= 1
        else:
            self.emit(f'</{tag}>')

    def handle_data(self, data): self.emit(data)
    def handle_entityref(self, name): self.emit(f'&{name};')
    def handle_charref(self, name): self.emit(f'&#{name};')
    def handle_comment(self, data): self.emit(f'<!--{data}-->')
    def handle_decl(self, decl): self.emit(f'<!{decl}>')


def only(lang, text):
    f = LanguageFilter(lang)
    f.feed(text)
    f.close()
    return ''.join(f.out)


def url(lang):
    return f'{DOMAIN}/' + ('' if lang == 'en' else lang + '/')


def faq_pairs(text):
    clean = lambda s: html.unescape(re.sub(r'<[^>]+>', '', s)).strip()
    return [(clean(q), clean(a)) for q, a in
            re.findall(r'<details class="card faq"><summary>(.*?)</summary>\s*<p>(.*?)</p>', text, re.S)]


def head(lang, up, faq):
    title, desc, keywords = SEO[lang]
    alternates = '\n'.join(f'<link rel="alternate" hreflang="{l}" href="{url(l)}">' for l in LANGS)
    data = [{
        '@context': 'https://schema.org',
        '@type': 'SoftwareApplication',
        'name': 'ExoCalc',
        'operatingSystem': 'macOS 12 or later, Windows 10/11',
        'applicationCategory': 'UtilitiesApplication',
        'applicationSubCategory': 'Calculator',
        'offers': {'@type': 'Offer', 'price': '0', 'priceCurrency': 'USD'},
        'description': desc,
        'url': url(lang),
        'downloadUrl': 'https://git.exokey.top/yan/ExoCalc/releases/latest',
        'image': f'{DOMAIN}/media/sheet.png',
        'screenshot': [f'{DOMAIN}/media/sheet.png'],
        'inLanguage': ['en', 'uk', 'ru'],
    }, {'@context': 'https://schema.org', '@type': 'FAQPage', 'mainEntity': [
        {'@type': 'Question', 'name': q, 'acceptedAnswer': {'@type': 'Answer', 'text': a}} for q, a in faq]}]
    ld = json.dumps(data, ensure_ascii=False, indent=1)
    return f'''<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{html.escape(title)}</title>
<meta name="description" content="{html.escape(desc)}">
<meta name="keywords" content="{html.escape(keywords)}">
<link rel="canonical" href="{url(lang)}">
{alternates}
<link rel="alternate" hreflang="x-default" href="{url('en')}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="ExoCalc">
<meta property="og:title" content="{html.escape(title)}">
<meta property="og:description" content="{html.escape(desc)}">
<meta property="og:image" content="{DOMAIN}/media/sheet.png">
<meta property="og:url" content="{url(lang)}">
<meta property="og:locale" content="{OG_LOCALE[lang]}">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" href="{up}media/favicon.ico" sizes="48x48">
<link rel="icon" href="{up}media/favicon.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="{up}media/apple-touch-icon.png">
<link rel="manifest" href="{up}media/site.webmanifest">
<meta name="theme-color" content="#f5f5f7" media="(prefers-color-scheme: light)">
<meta name="theme-color" content="#000000" media="(prefers-color-scheme: dark)">
<link rel="stylesheet" href="{up}style.css">
<script src="{up}site.js"></script>
<script type="application/ld+json">
{ld}
</script>'''


def switcher(lang, up):
    links = []
    for l in LANGS:
        href = (up + ('' if l == 'en' else l + '/')) or './'
        current = ' aria-current="true"' if l == lang else ''
        links.append(f'<a href="{href}" hreflang="{l}" lang="{l}" data-lang="{l}"{current}>{LABEL[l]}</a>')
    return '<nav class="langs" aria-label="Language">' + ''.join(links) + '</nav>'


def main():
    source = open(os.path.join(SITE, 'index.html')).read()
    for lang in LANGS:
        text = only(lang, source)
        up = '' if lang == 'en' else '../'
        text = text.replace('{{HEAD}}', head(lang, up, faq_pairs(text)))
        text = text.replace('{{LANGS}}', switcher(lang, up)).replace('{{LANG}}', lang)
        text = re.sub(r'(src|href)="media/', r'\1="' + up + 'media/', text)
        assert '{{' not in text, (lang, re.findall(r'\{\{\w+\}\}', text))
        folder = OUT if lang == 'en' else os.path.join(OUT, lang)
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, 'index.html'), 'w') as f:
            f.write(text)
        print(lang, len(text))
    today = date.today().isoformat()
    entries = []
    for lang in LANGS:
        alts = ''.join(f'\n    <xhtml:link rel="alternate" hreflang="{l}" href="{url(l)}"/>' for l in LANGS)
        entries.append(f'  <url>\n    <loc>{url(lang)}</loc>\n    <lastmod>{today}</lastmod>{alts}\n  </url>')
    with open(os.path.join(OUT, 'sitemap.xml'), 'w') as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n'
                '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
                + '\n'.join(entries) + '\n</urlset>\n')
    with open(os.path.join(OUT, 'robots.txt'), 'w') as f:
        f.write(f'User-agent: *\nAllow: /\n\nSitemap: {DOMAIN}/sitemap.xml\n')


if __name__ == '__main__':
    main()
