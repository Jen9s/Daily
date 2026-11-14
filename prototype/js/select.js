/* Daily.select — rounded custom dropdowns layered over native <select> elements.
 * The native <select> stays in the form as the source of truth (value, change events,
 * disabled state, options); this only replaces its visual button and popup list.
 */
(function (root) {
  'use strict';

  var openState = null; // { select, btn, pop }

  function labelOf(select) {
    var opt = select.options[select.selectedIndex];
    return opt ? opt.textContent : '';
  }

  /* Bring one button in line with its <select> (label, disabled, aria). */
  function syncOne(select) {
    var btn = select._dailyBtn;
    if (!btn) return;
    btn.querySelector('.select-label').textContent = labelOf(select);
    btn.disabled = select.disabled;
    var lbl = select.closest('label');
    var cap = lbl && lbl.querySelector(':scope > span');
    if (cap) btn.setAttribute('aria-label', cap.textContent + ': ' + labelOf(select));
  }

  function syncAll(scope) {
    (scope || document).querySelectorAll('select.native-select').forEach(syncOne);
  }

  function enhance(select) {
    if (select._dailyBtn) return;
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'select-btn';
    btn.setAttribute('aria-haspopup', 'listbox');
    btn.setAttribute('aria-expanded', 'false');
    btn.innerHTML = '<span class="select-label"></span><span class="select-chev" aria-hidden="true">▼</span>';
    select.classList.add('native-select');
    select.tabIndex = -1;
    select.setAttribute('aria-hidden', 'true');
    select.insertAdjacentElement('afterend', btn);
    select._dailyBtn = btn;

    btn.addEventListener('click', function (e) {
      // Inside a <label>, a click would otherwise also be forwarded to the select.
      e.preventDefault();
      if (openState && openState.select === select) close(true);
      else open(select);
    });
    btn.addEventListener('keydown', function (e) {
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        open(select);
      }
    });

    // Options/labels rebuilt by the app (language switch, linked-item lists) or disabled toggled.
    new MutationObserver(function () {
      syncOne(select);
    }).observe(select, { childList: true, subtree: true, characterData: true, attributes: true, attributeFilter: ['disabled'] });
    select.addEventListener('change', function () {
      syncOne(select);
    });
    syncOne(select);
  }

  function choose(select, value) {
    if (select.value !== value) {
      select.value = value;
      select.dispatchEvent(new Event('input', { bubbles: true }));
      select.dispatchEvent(new Event('change', { bubbles: true }));
    }
    syncOne(select);
  }

  function position(btn, pop) {
    var r = btn.getBoundingClientRect();
    var vh = window.innerHeight;
    pop.style.left = r.left + 'px';
    pop.style.width = r.width + 'px';
    var below = vh - r.bottom - 12;
    var h = Math.min(pop.scrollHeight, 260);
    if (below < h && r.top > below) {
      pop.classList.add('above');
      pop.style.top = '';
      pop.style.bottom = vh - r.top + 6 + 'px';
    } else {
      pop.classList.remove('above');
      pop.style.bottom = '';
      pop.style.top = r.bottom + 6 + 'px';
    }
  }

  function focusOpt(pop, i) {
    var opts = pop.querySelectorAll('.select-opt');
    if (!opts.length) return;
    var idx = Math.max(0, Math.min(opts.length - 1, i));
    opts.forEach(function (o, k) {
      o.classList.toggle('active', k === idx);
    });
    opts[idx].focus();
  }

  function open(select) {
    close(false);
    if (select.disabled) return;
    var btn = select._dailyBtn;
    var pop = document.createElement('ul');
    pop.className = 'select-pop';
    pop.setAttribute('role', 'listbox');
    var selIdx = 0;
    Array.prototype.forEach.call(select.options, function (o, i) {
      if (o.hidden) return;
      var li = document.createElement('li');
      li.className = 'select-opt';
      li.setAttribute('role', 'option');
      li.tabIndex = -1;
      li.dataset.value = o.value;
      li.textContent = o.textContent;
      if (i === select.selectedIndex) {
        li.setAttribute('aria-selected', 'true');
        selIdx = pop.children.length;
      }
      pop.appendChild(li);
    });

    pop.addEventListener('click', function (e) {
      var li = e.target.closest('.select-opt');
      if (!li) return;
      choose(select, li.dataset.value);
      close(true);
    });
    pop.addEventListener('keydown', function (e) {
      var opts = Array.prototype.slice.call(pop.querySelectorAll('.select-opt'));
      var cur = opts.indexOf(document.activeElement);
      if (e.key === 'ArrowDown') {
        e.preventDefault();
        focusOpt(pop, cur + 1);
      } else if (e.key === 'ArrowUp') {
        e.preventDefault();
        focusOpt(pop, cur - 1);
      } else if (e.key === 'Home') {
        e.preventDefault();
        focusOpt(pop, 0);
      } else if (e.key === 'End') {
        e.preventDefault();
        focusOpt(pop, opts.length - 1);
      } else if (e.key === 'Enter' || e.key === ' ') {
        e.preventDefault();
        if (cur >= 0) choose(select, opts[cur].dataset.value);
        close(true);
      } else if (e.key === 'Escape') {
        // Close only the dropdown, not the dialog behind it.
        e.preventDefault();
        e.stopPropagation();
        close(true);
      } else if (e.key === 'Tab') {
        close(false);
      }
    });

    // Must live inside the open <dialog> to render above its backdrop (top layer).
    var host = btn.closest('dialog') || document.body;
    host.appendChild(pop);
    position(btn, pop);
    btn.setAttribute('aria-expanded', 'true');
    openState = { select: select, btn: btn, pop: pop };
    focusOpt(pop, selIdx);
  }

  function close(refocus) {
    if (!openState) return;
    var s = openState;
    openState = null;
    s.btn.setAttribute('aria-expanded', 'false');
    if (s.pop.parentNode) s.pop.parentNode.removeChild(s.pop);
    if (refocus) s.btn.focus();
  }

  function init(scope) {
    (scope || document).querySelectorAll('dialog select').forEach(enhance);

    // Outside click closes the dropdown (capture so dialog backdrop handling doesn't also fire).
    document.addEventListener(
      'pointerdown',
      function (e) {
        if (!openState) return;
        if (openState.pop.contains(e.target) || openState.btn.contains(e.target)) return;
        close(false);
        e.stopPropagation();
        e.preventDefault();
      },
      true
    );
    document.addEventListener(
      'click',
      function (e) {
        // Swallow the click that follows an outside pointerdown which closed a dropdown.
        if (closingClick) {
          closingClick = false;
          e.stopPropagation();
          e.preventDefault();
        }
      },
      true
    );
    // Escape on the dropdown must not reach the dialog's cancel handling.
    document.addEventListener(
      'keydown',
      function (e) {
        if (openState && e.key === 'Escape') {
          e.preventDefault();
          e.stopPropagation();
          close(true);
        }
      },
      true
    );
    window.addEventListener('resize', function () {
      close(false);
    });
    document.addEventListener(
      'scroll',
      function (e) {
        if (openState && !openState.pop.contains(e.target)) close(false);
      },
      true
    );
    document.addEventListener('close', function () {
      close(false);
    }, true);
  }

  var closingClick = false;
  // Mark outside pointerdowns that closed a dropdown so their click is swallowed.
  document.addEventListener(
    'pointerdown',
    function (e) {
      if (openState && !openState.pop.contains(e.target) && !openState.btn.contains(e.target)) closingClick = true;
    },
    true
  );

  root.Daily = root.Daily || {};
  root.Daily.select = { init: init, enhance: enhance, sync: syncAll, close: close };
})(window);
