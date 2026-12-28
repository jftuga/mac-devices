// Holds the fixed parts of the HTML page: styles, script and icons.
// They are string literals because a Swift package resource would need a bundle installed beside the binary.

/// Static content that HTMLRenderer places in every page.
enum HTMLAssets {
    static let copyIcon = "<svg class=\"icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><rect x=\"9\" y=\"9\" width=\"11\" height=\"11\" rx=\"2.5\"/><path d=\"M15 5.5A1.5 1.5 0 0 0 13.5 4h-8A1.5 1.5 0 0 0 4 5.5v8A1.5 1.5 0 0 0 5.5 15\"/></svg>"

    static let sunIcon = "<svg class=\"icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><circle cx=\"12\" cy=\"12\" r=\"4\"/><path d=\"M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4\"/></svg>"
    static let moonIcon = "<svg class=\"icon\" viewBox=\"0 0 24 24\" aria-hidden=\"true\"><path d=\"M20.5 14.5A8.8 8.8 0 1 1 9.5 3.5a7 7 0 0 0 11 11z\"/></svg>"

    /// Colors for dark mode, used both when the system is dark and when the reader picks dark.
    private static let darkColors = "color-scheme:dark;--bg:#0b1518;--ink:#e6eff1;--soft:#9cb0b7;--line:#22353b;--field:#14242a;--accent:#62c8df;--virtual:#ffab66;--sea:#084759;--sea-deep:#052f3c"

    /// Line-drawn SVG shapes on a 24 by 24 grid.
    static func iconShapes(for category: DeviceCategory) -> String {
        switch category {
        case .camera: #"<rect x="2.5" y="6" width="13" height="12" rx="2.5"/><path d="M15.5 10.5 21.5 7.5v9l-6-3"/>"#
        case .microphone: #"<rect x="9" y="2.5" width="6" height="11.5" rx="3"/><path d="M5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v3.5"/>"#
        case .audioOutput: #"<path d="M3 9.5v5h3.5L11.5 19V5L6.5 9.5zM15 9a4.2 4.2 0 0 1 0 6M17.8 6.2a8.2 8.2 0 0 1 0 11.6"/>"#
        case .display: #"<rect x="2.5" y="4" width="19" height="12.5" rx="2"/><path d="M12 16.5v4M8 20.5h8"/>"#
        case .disk: #"<path d="M5.5 5h13l3 8.5v4a2 2 0 0 1-2 2h-15a2 2 0 0 1-2-2v-4zM2.5 13.5h19M17.5 16.5h.01"/>"#
        case .volume: #"<ellipse cx="12" cy="5.5" rx="8.5" ry="3"/><path d="M3.5 5.5v13c0 1.7 3.8 3 8.5 3s8.5-1.3 8.5-3v-13M3.5 12c0 1.7 3.8 3 8.5 3s8.5-1.3 8.5-3"/>"#
        case .usb: #"<path d="M12 21.5V3M9.5 5.5 12 2.5l2.5 3M12 17l-5.5-3.5v-3M12 14l5.5-3V8.5"/><circle cx="6.5" cy="9" r="1.5"/><path d="M16 5.5h3v3h-3z"/>"#
        case .thunderbolt: #"<path d="M13.5 2.5 5 13.5h6l-.5 8L19 10.5h-6z"/>"#
        case .bluetooth: #"<path d="m6.5 7.5 11 9-5.5 5v-19l5.5 5-11 9"/>"#
        case .network: #"<circle cx="12" cy="12" r="9.5"/><path d="M2.5 12h19M12 2.5c5.3 5.5 5.3 13.5 0 19M12 2.5c-5.3 5.5-5.3 13.5 0 19"/>"#
        }
    }

    static let style = """
        :root{color-scheme:light;--bg:#fff;--ink:#10242b;--soft:#51666e;--line:#d9e3e6;--field:#eef4f5;--accent:#00647d;--virtual:#ad4500;--sea:#00647d;--sea-deep:#004e63;--round:ui-rounded,"SF Pro Rounded",-apple-system,system-ui,sans-serif}
        /* Dark colors are for screens only, because light text would be unreadable on paper. */
        @media screen and (prefers-color-scheme:dark){:root:not([data-theme=light]){\(darkColors)}}
        @media screen{:root[data-theme=dark]{\(darkColors)}}
        *{box-sizing:border-box;min-width:0}
        [hidden]{display:none!important}
        html{--clearance:calc(var(--tools-height,69px) + 15px);scroll-behavior:smooth;scroll-padding-top:var(--clearance);-webkit-text-size-adjust:100%}
        body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 -apple-system,system-ui,sans-serif;overflow-x:clip}
        h1,h2,h3,p,ul,dl,dd,fieldset{margin:0;padding:0;border:0}
        ul{list-style:none}
        :focus-visible{outline:3px solid var(--accent);outline-offset:2px}
        .icon{width:24px;height:24px;flex:none;fill:none;stroke:currentColor;stroke-width:1.6;stroke-linecap:round;stroke-linejoin:round}

        header{background:linear-gradient(var(--sea),var(--sea-deep));color:#fff;padding:20px max(4vw,16px) 32px}
        header :focus-visible{outline-color:#fff}
        .top{display:flex;flex-wrap:wrap;justify-content:space-between;align-items:center;gap:4px 24px;max-width:1240px;margin:0 auto 24px;font-size:15px}
        .top>span{font-weight:600}
        .top div{display:flex;align-items:center;gap:16px}
        .top .theme{gap:0;padding:3px;border-radius:12px;background:#ffffff1f}
        .theme button{display:grid;place-items:center;width:40px;height:34px;padding:0;border:0;border-radius:9px;background:none;color:#fff;cursor:pointer}
        .theme button:hover{background:#ffffff1f}
        .theme button[aria-pressed=true]{background:#fff;color:#00566c}
        .theme .icon{width:20px;height:20px}
        .stage{display:grid;grid-template-columns:minmax(0,1fr) auto minmax(0,1fr);align-items:center;gap:20px 56px;max-width:1240px;margin:auto}
        .identity,.compute{justify-self:center;font-size:15px;line-height:1.55;overflow-wrap:anywhere}
        .identity b,.compute b{font:600 26px/1.3 var(--round)}
        .compute b{display:inline-block;min-width:1.4em;font-variant-numeric:tabular-nums}
        /* Kept at the bottom so the cables always meet the Mac, even when the text beside it is taller. */
        .mac{grid-column:2;align-self:end;width:min(285px,72vw);margin:0 auto}
        .lid{display:grid;aspect-ratio:16/10;padding:8px;border-radius:14px 14px 0 0;background:#07181e}
        .screen{display:grid;place-content:center;text-align:center;border-radius:7px 7px 2px 2px;background:linear-gradient(155deg,#fff 30%,#bfe6f0);color:#073f4f}
        h1{font:600 18px/1.1 var(--round)}
        h1 b{display:block;font-size:min(78px,22vw);line-height:.95;letter-spacing:-.03em}
        .screen p{margin-top:6px;font-size:13px}
        .deck{height:11px;margin:0 -9%;border-radius:2px 2px 10px 10px;background:linear-gradient(#f6f9fa,#9fb0b6)}
        .deck::before{content:"";display:block;width:18%;height:4px;margin:auto;border-radius:0 0 5px 5px;background:#8b9da4}

        nav{width:min(100%,1240px,var(--n)*150px);margin:auto}
        .cables{display:block;width:100%;height:84px;overflow:visible;fill:none;stroke:#fff;stroke-width:3;animation:plug .9s ease-out}
        .cables path{vector-effect:non-scaling-stroke}
        .cables .empty{stroke-width:1.5;stroke-dasharray:3 7;opacity:.55}
        @keyframes plug{from{clip-path:inset(0 0 100% 0)}to{clip-path:inset(0 0 0 0)}}
        nav ul{display:grid;grid-template-columns:repeat(var(--n),minmax(0,1fr))}
        nav a{display:flex;flex-direction:column;align-items:center;gap:8px;height:100%;padding:0 4px 6px;border-radius:14px;color:#fff;font-size:14px;line-height:1.3;text-align:center;text-decoration:none}
        nav i{display:grid;place-items:center;width:44px;height:44px;flex:none;border-radius:13px;background:#fff;color:#00566c;transition:transform .15s}
        nav .icon{width:20px;height:20px}
        nav a:hover i{transform:translateY(3px)}
        nav a.empty i{background:none;color:#fff;box-shadow:inset 0 0 0 1.5px #ffffff80}
        nav b{display:block;font:600 26px/1.2 var(--round)}
        nav em{display:block;font-style:normal;font-size:13px;color:#ffcb9e}

        ::highlight(search){background-color:#ffe066;color:#10242b}
        #tools{position:sticky;top:0;z-index:1;display:flex;flex-wrap:wrap;gap:10px 16px;padding:12px max(4vw,16px,(100vw - 1240px)/2);background:var(--bg);border-bottom:1px solid var(--line)}
        /* The page's scroll padding treats the area behind the toolbar as out of view, so focusing a control there would scroll the page. This moves the area that has to be in view below the padding. */
        #tools *{scroll-margin:calc(-1*var(--clearance)) 0 var(--clearance)}
        #search{flex:1 1 260px;height:44px;padding:0 16px;border:0;border-radius:12px;background:var(--field);color:inherit;font:inherit;-webkit-appearance:none;appearance:none}
        #search::placeholder{color:var(--soft);opacity:1}
        fieldset{display:flex;padding:3px;border-radius:12px;background:var(--field)}
        legend,fieldset input{position:absolute;opacity:0;pointer-events:none}
        fieldset span{display:block;padding:7px 16px;border-radius:9px;font-size:15px;cursor:pointer}
        fieldset :checked+span{background:var(--accent);color:var(--bg);font-weight:600}
        fieldset :focus-visible+span{outline:3px solid var(--accent);outline-offset:2px}
        #categories{flex:0 0 100%;flex-wrap:wrap;align-items:center;gap:6px;padding:0;background:none}
        #categories label{flex:none}
        #categories span{position:relative;display:flex;align-items:center;gap:7px;padding:5px 10px 5px 8px;border-radius:9px;background:none;box-shadow:inset 0 0 0 1px var(--line);color:var(--soft);font-size:14px;font-weight:400;white-space:nowrap}
        #categories span::before{content:"";width:14px;height:14px;flex:none;border:1.5px solid var(--soft);border-radius:4px}
        #categories :checked+span{background:var(--field);box-shadow:none;color:var(--ink)}
        #categories :checked+span::before{border-color:var(--accent);background:var(--accent)}
        /* The tick is drawn, because a character would be read out as part of the label. */
        #categories :checked+span::after{content:"";position:absolute;left:13px;top:calc(50% - 5px);width:4px;height:8px;border:solid var(--bg);border-width:0 2px 2px 0;transform:rotate(45deg)}
        #categories .empty span{color:var(--soft)}
        #categories .empty span::before,#categories .empty span::after{opacity:.5}
        #categories div{display:flex;margin-left:auto}
        #categories button{padding:5px 9px;border:0;border-radius:9px;background:none;color:var(--accent);font:inherit;font-size:14px;font-weight:600;cursor:pointer}
        #categories button:hover{background:var(--field)}

        main{max-width:1240px;margin:auto;padding:16px 0 56px;width:calc(100% - 2*max(4vw,16px))}
        section{display:grid;grid-template-columns:210px minmax(0,1fr);gap:0 32px;padding:28px 0 12px}
        section:not([hidden])~section{border-top:1px solid var(--line)}
        h2{position:sticky;top:calc(var(--clearance) + 12px);align-self:start;display:flex;gap:10px;padding:12px 0;font:600 19px/1.25 var(--round)}
        h2 .icon{color:var(--accent)}
        h2 b{color:var(--soft);font-weight:500;white-space:nowrap}
        section li{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1.1fr) minmax(0,1.3fr);gap:10px 28px;padding:14px 0}
        section li:not([hidden])~li{border-top:1px solid var(--line)}
        summary{padding:14px 0;color:var(--soft);cursor:pointer}
        summary:hover{color:var(--ink)}
        summary b{font-weight:500}
        details li{border-top:1px solid var(--line)}
        /* The search can hide every row above the summary, which would leave this line on its own. */
        ul:has(>li:not([hidden]))+details{border-top:1px solid var(--line)}
        h3{font-size:17px;font-weight:600;line-height:1.35;overflow-wrap:anywhere}
        .who p{color:var(--soft);font-size:14px;overflow-wrap:anywhere}
        .who .tags{display:flex;flex-wrap:wrap;gap:4px 12px;margin-top:4px;color:var(--ink)}
        .tags span{display:flex;align-items:center;gap:6px}
        .tags span::before{content:"";width:9px;height:9px;border-radius:50%;border:1.5px solid var(--soft)}
        .tags .off{color:var(--soft)}
        .tags .on::before{background:var(--accent);border-color:var(--accent)}
        .tags .virtual{color:var(--virtual);font-weight:600}
        .tags .virtual::before{border:1.5px dashed var(--virtual);border-radius:2px}
        dl{display:grid;grid-template-columns:repeat(auto-fill,minmax(112px,1fr));gap:8px 16px}
        dt{color:var(--soft);font-size:13px}
        dd{font-size:15px;font-variant-numeric:tabular-nums;overflow-wrap:anywhere}
        .meter{display:flex;align-items:center;gap:12px;margin-top:12px;font-size:14px;white-space:nowrap}
        .meter div{flex:1;height:8px;border-radius:4px;background:var(--line);overflow:hidden}
        .meter i{display:block;height:100%;background:var(--accent)}
        .id{display:flex;align-items:start;justify-content:end;gap:4px}
        code{padding:3px 0;font:13px/1.5 ui-monospace,SFMono-Regular,Menlo,monospace;color:var(--soft);overflow-wrap:anywhere}
        .id button{display:grid;place-items:center;flex:none;width:32px;height:32px;margin-top:-3px;padding:0;border:0;border-radius:8px;background:none;color:var(--soft);cursor:pointer}
        .id button:hover{background:var(--field);color:var(--ink)}
        .id button .icon{width:18px;height:18px}
        .id .copied::after{content:"\\2713";font:600 18px/1 -apple-system,system-ui,sans-serif;color:var(--accent)}
        .id .copied .icon{display:none}
        .none,.failure,#no-match{padding:13px 0;color:var(--soft)}
        .failure{color:var(--virtual);overflow-wrap:anywhere}
        #no-match{text-align:center;padding:72px 0}
        footer{display:flex;flex-wrap:wrap;justify-content:space-between;gap:4px 24px;padding:20px max(4vw,16px,(100vw - 1240px)/2) 32px;border-top:1px solid var(--line);color:var(--soft);font-size:14px}
        footer a{color:var(--accent)}

        @media(max-width:1020px){section{grid-template-columns:minmax(0,1fr)}h2{position:static}}
        @media(max-width:860px){
        .stage{grid-template-columns:repeat(2,minmax(0,1fr));gap:24px 20px;max-width:560px}.mac{grid-area:1/1/2/3}.identity,.compute{grid-row:2;align-self:start;justify-self:start}
        nav{width:min(100%,560px);margin-top:28px}.cables{display:none}
        nav ul{grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
        nav a{flex-direction:row;text-align:left;gap:12px;padding:0}
        nav b{display:inline;font-size:18px}
        }
        @media(max-width:700px){section li{grid-template-columns:minmax(0,1fr)}.id{justify-content:start}.top div{flex:1 0 100%;justify-content:space-between}.top .theme{flex:none}fieldset{flex:0 0 100%}fieldset label{flex:1;text-align:center}}
        /* Here the toolbar would cover too much of the window. */
        @media(max-width:700px),(max-height:500px){html{--clearance:0px}#tools{position:static}}
        @media(prefers-reduced-motion:reduce){html{scroll-behavior:auto}.cables{animation:none}nav i{transition:none}}
        @media print{#tools,.theme,.id button{display:none!important}body{print-color-adjust:exact;-webkit-print-color-adjust:exact}section{display:block}h2{position:static;break-after:avoid}summary{break-after:avoid}section li{break-inside:avoid}}
        """

    /// Runs the theme buttons, which every page has.
    static let themeScript = """
        {
        // The page follows the system until the reader picks a theme, and again after a reload.
        const theme = document.querySelector('.theme'), systemIsDark = matchMedia('(prefers-color-scheme: dark)');
        const showTheme = () => {
          const current = document.documentElement.dataset.theme ?? (systemIsDark.matches ? 'dark' : 'light');
          for (const button of theme.children) button.setAttribute('aria-pressed', button.value === current);
        };
        theme.addEventListener('click', event => {
          const button = event.target.closest('button');
          if (!button) return;
          document.documentElement.dataset.theme = button.value;
          showTheme();
        });
        systemIsDark.addEventListener('change', showTheme);
        showTheme();
        theme.hidden = false;
        }
        """

    /// Runs search, filtering and copying. It needs the toolbar and the list of devices.
    static let deviceScript = """
        {
        const tools = document.getElementById('tools'), search = document.getElementById('search');
        // Ignores case and lets typed straight quotes match curly ones, which macOS puts in names such as "John’s iPhone".
        // Characters whose lowercase form has another length are kept, so positions still fit the original text.
        const fold = text => text.replace(/[‘’]/g, "'").replace(/[“”]/g, '"').replace(/./gsu, character => {
          const lower = character.toLowerCase();
          return lower.length === character.length ? lower : character;
        });

        // Some file systems store an accented letter as two characters, so each word is searched for in both forms.
        const wordsIn = query => fold(query).split(/\\s+/).filter(Boolean).map(word => [...new Set([word.normalize('NFC'), word.normalize('NFD')])]);

        // Each piece of text is kept apart, so a word cannot match across two fields.
        const textsIn = element => {
          const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT);
          const texts = [];
          while (walker.nextNode()) texts.push({node: walker.currentNode, text: fold(walker.currentNode.data)});
          return texts;
        };

        const sections = [...document.querySelectorAll('section')].map(element => ({
          element,
          titles: textsIn(element.querySelector('h2 span')),
          count: element.querySelector('h2 b'),
          rows: [...element.querySelectorAll('li')].map(row => ({row, texts: textsIn(row)}))
        }));

        // Devices that are not in use are folded away. A search or a printout opens them, and then puts them back as they were.
        const folds = [...document.querySelectorAll('main details')].map(element => ({
          element,
          count: element.querySelector('summary b'),
          rows: [...element.querySelectorAll('li')]
        }));
        const keepFolds = () => {
          const states = folds.map(({element}) => element.open);
          return () => folds.forEach(({element}, index) => { element.open = states[index]; });
        };
        let restoreAfterFilter = null, restoreAfterPrint = null;

        // There are no checkboxes when the page has only one device type.
        const checkboxes = [...tools.querySelectorAll('[name=category]')];
        const noMatch = document.getElementById('no-match');

        const countText = (shown, total) => shown === total ? shown : `${shown} of ${total}`;

        const filterFolds = isFiltering => {
          if (isFiltering) restoreAfterFilter ??= keepFolds();
          for (const {element, count, rows} of folds) {
            const shown = rows.filter(row => !row.hidden).length;
            element.hidden = shown === 0;
            count.textContent = countText(shown, rows.length);
            if (isFiltering) element.open = true;
          }
          if (isFiltering) return;
          restoreAfterFilter?.();
          restoreAfterFilter = null;
        };

        const matchRanges = (texts, forms) => texts.flatMap(({node, text}) => forms.flatMap(word => {
          const ranges = [];
          for (let start = text.indexOf(word); start !== -1; start = text.indexOf(word, start + word.length)) {
            const range = new Range();
            range.setStart(node, start);
            range.setEnd(node, start + word.length);
            ranges.push(range);
          }
          return ranges;
        }));

        const applyFilters = () => {
          const words = wordsIn(search.value);
          const type = tools.querySelector('[name=type]:checked')?.value ?? '';
          const isFiltering = words.length > 0 || type !== '';
          const unchecked = new Set(checkboxes.filter(checkbox => !checkbox.checked).map(checkbox => checkbox.value));
          const matched = [];
          let total = 0;
          for (const {element, titles, count, rows} of sections) {
            if (unchecked.has(element.id)) {
              element.hidden = true;
              continue;
            }
            let shown = 0;
            for (const {row, texts} of rows) {
              const searchable = [...titles, ...texts];
              const matches = (!type || row.dataset.type === type) && words.every(forms => searchable.some(({text}) => forms.some(form => text.includes(form))));
              row.hidden = !matches;
              if (!matches) continue;
              shown++;
              matched.push(...texts);
            }
            if (shown > 0) matched.push(...titles);
            element.hidden = isFiltering && shown === 0;
            count.textContent = countText(shown, rows.length);
            total += shown;
          }
          filterFolds(isFiltering);
          const isNothingChecked = unchecked.size === sections.length;
          noMatch.textContent = isNothingChecked ? 'No device types are selected.' : unchecked.size > 0 ? 'No devices match. Some device types are hidden.' : 'No devices match.';
          noMatch.hidden = !isNothingChecked && (!isFiltering || total > 0);
          // Older browsers cannot highlight text without changing the page, so there the search only filters.
          if (!CSS.highlights) return;
          const highlight = new Highlight();
          for (const range of matchRanges(matched, words.flat())) highlight.add(range);
          CSS.highlights.set('search', highlight);
        };

        // Leaves the checkboxes alone, so that clearing a search does not undo a selection of device types.
        const clearFilters = () => {
          search.value = '';
          const anyType = tools.querySelector('[name=type][value=""]');
          if (anyType) anyType.checked = true;
          applyFilters();
        };

        const copy = async button => {
          const code = button.previousElementSibling;
          try {
            await navigator.clipboard.writeText(code.textContent);
          } catch {
            // Some browsers block clipboard access for local files, so leave the ID selected for Command-C.
            getSelection().selectAllChildren(code);
            return;
          }
          button.classList.add('copied');
          setTimeout(() => button.classList.remove('copied'), 1200);
        };

        tools.hidden = false;
        tools.addEventListener('input', applyFilters);
        tools.addEventListener('submit', event => event.preventDefault());
        for (const button of document.querySelectorAll('.id button')) {
          button.hidden = false;
          button.addEventListener('click', () => copy(button));
        }
        for (const button of tools.querySelectorAll('button')) {
          button.addEventListener('click', () => {
            for (const checkbox of checkboxes) checkbox.checked = button.value === 'all';
            applyFilters();
          });
        }
        // The toolbar gets taller when its controls wrap, and the headings below it have to stay clear of it.
        const measureTools = () => document.documentElement.style.setProperty('--tools-height', `${tools.offsetHeight}px`);
        // The observer first reports after this script, which is too late for a link to a section that is followed right away.
        measureTools();
        new ResizeObserver(measureTools).observe(tools);
        // A filter could have hidden the section a device type links to.
        document.querySelector('nav').addEventListener('click', event => {
          const link = event.target.closest('a');
          if (!link) return;
          const checkbox = checkboxes.find(({value}) => link.hash === `#${value}`);
          if (checkbox) checkbox.checked = true;
          clearFilters();
        });
        document.addEventListener('keydown', event => {
          // Escape also cancels text being composed with an input method, such as Japanese.
          if (event.isComposing) return;
          if (event.key === '/' && document.activeElement !== search && !event.metaKey && !event.ctrlKey) { event.preventDefault(); search.focus(); }
          if (event.key === 'Escape') clearFilters();
        });
        addEventListener('beforeprint', () => {
          restoreAfterPrint ??= keepFolds();
          for (const {element} of folds) element.open = true;
        });
        addEventListener('afterprint', () => {
          restoreAfterPrint?.();
          restoreAfterPrint = null;
        });
        // Browsers can restore the controls after a reload or when going back, and some do it only after this script has run.
        addEventListener('pageshow', applyFilters);
        applyFilters();
        }
        """
}
