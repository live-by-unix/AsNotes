/* AsNotes browser demo — functional notebook + drawing canvas.
 * Persists to localStorage. Not a substitute for the native PencilKit app. */
(function () {
  'use strict';

  var STORAGE_KEY = 'asnotes-demo-v1';
  var W = 794, H = 1123; // ~96dpi letter page

  var state = load() || { notebooks: [], activeId: null };

  function load() {
    try { return JSON.parse(localStorage.getItem(STORAGE_KEY)); } catch (e) { return null; }
  }
  function save() {
    try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state)); } catch (e) { /* quota */ }
  }

  function uid() { return 'nb_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 7); }
  function newPage(paper) {
    return { id: uid(), paper: paper || 'blank', strokes: [], texts: [], redo: [] };
  }
  function activeNotebook() {
    return state.notebooks.find(function (n) { return n.id === state.activeId; });
  }
  function activePage() {
    var nb = activeNotebook();
    if (!nb) return null;
    return nb.pages[nb.pageIndex] || nb.pages[0];
  }

  // ---------- Library ----------
  var listEl = document.getElementById('demo-list');
  function renderLibrary() {
    listEl.innerHTML = '';
    state.notebooks.forEach(function (nb) {
      var li = document.createElement('li');
      li.className = nb.id === state.activeId ? 'active' : '';
      li.innerHTML = '<span>' + escapeHtml(nb.title) + '</span><small>' + nb.pages.length + ' pg</small>';
      li.addEventListener('click', function () {
        state.activeId = nb.id;
        nb.pageIndex = nb.pageIndex || 0;
        save(); renderLibrary(); renderPage();
      });
      listEl.appendChild(li);
    });
  }
  function escapeHtml(s) {
    return s.replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  document.getElementById('demo-new-notebook').addEventListener('click', function () {
    var title = prompt('Notebook title', 'Untitled');
    if (title === null) return;
    var nb = { id: uid(), title: title || 'Untitled', pages: [newPage('ruled')], pageIndex: 0 };
    state.notebooks.push(nb);
    state.activeId = nb.id;
    save(); renderLibrary(); renderPage();
  });

  // ---------- Canvas ----------
  var canvas = document.getElementById('demo-canvas');
  var ctx = canvas.getContext('2d');
  var tool = 'pen';
  var color = '#1c1c1e';
  var width = 3;
  var drawing = null;
  var textMode = false;

  function renderPage() {
    var page = activePage();
    if (!page) { ctx.clearRect(0, 0, W, H); return; }
    drawPaper(page.paper);
    page.strokes.forEach(drawStroke);
    page.texts.forEach(function (t) {
      ctx.fillStyle = t.color || '#1c1c1e';
      ctx.font = (t.size || 28) + 'px -apple-system, sans-serif';
      ctx.fillText(t.text, t.x, t.y);
    });
    document.getElementById('demo-pageinfo').textContent =
      (activeNotebook().pageIndex + 1) + '/' + activeNotebook().pages.length;
    document.getElementById('demo-paper').value = page.paper;
  }

  function drawPaper(paper) {
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(0, 0, W, H);
    ctx.strokeStyle = '#c9d8f2';
    ctx.fillStyle = '#e0a0a0';
    ctx.lineWidth = 1;
    if (paper === 'ruled') {
      for (var y = 60; y < H; y += 32) {
        ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(W, y); ctx.stroke();
      }
      ctx.strokeStyle = '#e0a0a0';
      ctx.beginPath(); ctx.moveTo(70, 0); ctx.lineTo(70, H); ctx.stroke();
    } else if (paper === 'grid') {
      ctx.strokeStyle = '#dfe4ee';
      for (var x = 0; x <= W; x += 28) { ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, H); ctx.stroke(); }
      for (var y2 = 0; y2 <= H; y2 += 28) { ctx.beginPath(); ctx.moveTo(0, y2); ctx.lineTo(W, y2); ctx.stroke(); }
    } else if (paper === 'dotted') {
      ctx.fillStyle = '#b9c2d4';
      for (var dx = 28; dx < W; dx += 28)
        for (var dy = 28; dy < H; dy += 28) {
          ctx.beginPath(); ctx.arc(dx, dy, 1.6, 0, Math.PI * 2); ctx.fill();
        }
    }
  }

  function drawStroke(s) {
    if (s.erase) {
      ctx.save();
      ctx.globalCompositeOperation = 'destination-out';
      strokePath(s);
      ctx.restore();
      return;
    }
    ctx.strokeStyle = s.color;
    ctx.lineWidth = s.width;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.globalAlpha = s.tool === 'highlighter' ? 0.35 : 1;
    ctx.lineWidth = s.tool === 'highlighter' ? s.width * 4 : s.width;
    strokePath(s);
    ctx.globalAlpha = 1;
  }

  function strokePath(s) {
    if (s.points.length === 1) {
      ctx.beginPath();
      ctx.arc(s.points[0].x, s.points[0].y, ctx.lineWidth / 2, 0, Math.PI * 2);
      ctx.fillStyle = s.erase ? '#000' : s.color;
      ctx.fill();
      return;
    }
    ctx.beginPath();
    ctx.moveTo(s.points[0].x, s.points[0].y);
    for (var i = 1; i < s.points.length; i++) {
      var p = s.points[i];
      ctx.lineTo(p.x, p.y);
    }
    ctx.stroke();
  }

  function pos(e) {
    var r = canvas.getBoundingClientRect();
    return {
      x: (e.clientX - r.left) * (W / r.width),
      y: (e.clientY - r.top) * (H / r.height)
    };
  }

  canvas.addEventListener('pointerdown', function (e) {
    var page = activePage();
    if (!page) return;
    var p = pos(e);
    if (textMode) {
      var text = prompt('Text');
      if (text) {
        page.texts.push({ x: p.x, y: p.y, text: text, color: color, size: 28 });
        page.redo = [];
        save(); renderPage();
      }
      return;
    }
    canvas.setPointerCapture(e.pointerId);
    drawing = {
      tool: tool,
      color: color,
      width: width,
      erase: tool === 'eraser',
      points: [p]
    };
    if (tool === 'eraser') {
      // Eraser strokes are drawn with destination-out at composite time.
    }
    drawStroke(drawing);
  });

  canvas.addEventListener('pointermove', function (e) {
    if (!drawing) return;
    drawing.points.push(pos(e));
    // Incremental draw: redraw full page for correctness with eraser.
    renderPage();
    drawStroke(drawing);
  });

  function endStroke() {
    if (!drawing) return;
    var page = activePage();
    if (page && drawing.points.length > 0) {
      page.strokes.push(drawing);
      page.redo = [];
      save();
    }
    drawing = null;
    renderPage();
  }
  canvas.addEventListener('pointerup', endStroke);
  canvas.addEventListener('pointercancel', endStroke);

  // ---------- Toolbar ----------
  document.querySelectorAll('#demo-toolbar [data-tool]').forEach(function (btn) {
    btn.addEventListener('click', function () {
      document.querySelectorAll('#demo-toolbar [data-tool]').forEach(function (b) { b.classList.remove('active'); });
      btn.classList.add('active');
      tool = btn.dataset.tool;
      textMode = tool === 'text';
    });
  });
  document.getElementById('demo-color').addEventListener('input', function (e) { color = e.target.value; });
  document.getElementById('demo-width').addEventListener('input', function (e) { width = +e.target.value; });
  document.getElementById('demo-paper').addEventListener('change', function (e) {
    var page = activePage();
    if (page) { page.paper = e.target.value; save(); renderPage(); }
  });

  function gotoPage(delta) {
    var nb = activeNotebook();
    if (!nb) return;
    nb.pageIndex = (nb.pageIndex + delta + nb.pages.length) % nb.pages.length;
    save(); renderPage();
  }
  document.getElementById('demo-prev').addEventListener('click', function () { gotoPage(-1); });
  document.getElementById('demo-next').addEventListener('click', function () { gotoPage(1); });

  document.getElementById('demo-add-page').addEventListener('click', function () {
    var nb = activeNotebook();
    if (!nb) return;
    var page = activePage();
    nb.pages.splice(nb.pageIndex + 1, 0, newPage(page ? page.paper : 'blank'));
    nb.pageIndex += 1;
    save(); renderPage();
  });

  document.getElementById('demo-undo').addEventListener('click', function () {
    var page = activePage();
    if (!page || !page.strokes.length) return;
    page.redo.push(page.strokes.pop());
    save(); renderPage();
  });
  document.getElementById('demo-redo').addEventListener('click', function () {
    var page = activePage();
    if (!page || !page.redo.length) return;
    page.strokes.push(page.redo.pop());
    save(); renderPage();
  });

  document.getElementById('demo-export').addEventListener('click', function () {
    var page = activePage();
    if (!page) return;
    renderPage();
    var a = document.createElement('a');
    a.download = 'asnotes-page.png';
    a.href = canvas.toDataURL('image/png');
    a.click();
  });

  // ---------- Boot ----------
  if (!state.notebooks.length) {
    var nb = { id: uid(), title: 'Welcome to AsNotes', pages: [newPage('ruled')], pageIndex: 0 };
    state.notebooks.push(nb);
    state.activeId = nb.id;
    save();
  }
  if (!activeNotebook()) state.activeId = state.notebooks[0].id;
  renderLibrary();
  renderPage();
})();
