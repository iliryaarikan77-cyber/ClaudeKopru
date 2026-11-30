import bridge from '../../common/bridge.js';

// Saat ekranında bir satıra sığan yaklaşık karakter sayısı (30px font, 350px genişlik)
var LINE_LEN = 20;
var VISIBLE = 6;              // ekranda aynı anda görünen satır
var MAX_LINES = 120;          // saatin hafızasını korumak için ekranda tutulan en fazla satır
var TIMEOUT_MS = 45000;       // cevap gelmezse uyarı

// Klavye katmanları: 0 = harfler, 1 = Türkçe karakterler + rakam + noktalama
var LAYERS = [
    [
        ['q', 'w', 'e', 'r', 't', 'y', 'u', 'ı', 'o', 'p'],
        ['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l', 'i'],
        ['z', 'x', 'c', 'v', 'b', 'n', 'm']
    ],
    [
        ['ğ', 'ü', 'ş', 'ö', 'ç', '1', '2', '3', '4', '5'],
        ['6', '7', '8', '9', '0', '?', '!', '.', ',', "'"],
        ['-', ':', '(', ')', '+', '=', '/']
    ]
];
var LAYER_LABELS = ['ÇĞ?', 'abc'];

// Uzun metni saat ekranına sığan satırlara böler
function wrap(text, len) {
    var out = [];
    var paragraphs = String(text).split('\n');
    for (var p = 0; p < paragraphs.length; p++) {
        var words = paragraphs[p].split(' ');
        var cur = '';
        for (var i = 0; i < words.length; i++) {
            var w = words[i];
            if (w === '') { continue; }
            while (w.length > len) {
                if (cur) { out.push(cur); cur = ''; }
                out.push(w.substring(0, len));
                w = w.substring(len);
            }
            if (!cur) {
                cur = w;
            } else if ((cur + ' ' + w).length <= len) {
                cur = cur + ' ' + w;
            } else {
                out.push(cur);
                cur = w;
            }
        }
        if (cur) { out.push(cur); }
    }
    return out;
}

export default {
    data: {
        mode: 'chat',
        lines: [],
        view: [],
        offset: 0,
        status: '',
        draft: '',
        draftView: '|',
        layer: 0,
        layerLabel: 'ÇĞ?',
        row1: [],
        row2: [],
        row3: [],
        busy: false,
        nextId: 1,
        timer: null
    },

    onInit: function () {
        var self = this;
        this.applyLayer(0);
        this.addText('ai', "Merhaba! Soru sormak için Yaz'a dokun.");
        bridge.init(function (msg) {
            self.onMessage(msg);
        });
    },

    onDestroy: function () {
        bridge.close();
    },

    // ---------- Sohbet ----------
    addText: function (role, text) {
        var cls = role === 'user' ? 'user' : 'ai';
        var parts = wrap(text, LINE_LEN);
        var newLines = this.lines.slice(0);
        for (var i = 0; i < parts.length; i++) {
            var prefix = cls === 'user' ? (i === 0 ? '› ' : '  ') : '';
            newLines.push({ text: prefix + parts[i], cls: cls });
        }
        newLines.push({ text: ' ', cls: 'ai' });   // mesajlar arası boşluk
        if (newLines.length > MAX_LINES) {
            newLines = newLines.slice(newLines.length - MAX_LINES);
        }
        this.lines = newLines;
        this.scrollBottom();
    },

    // Ekranda aynı anda VISIBLE satır gösterilir; offset = ilk görünen satır
    refreshView: function () {
        var v = [];
        var end = Math.min(this.offset + VISIBLE, this.lines.length);
        for (var i = this.offset; i < end; i++) {
            v.push(this.lines[i].text);
        }
        this.view = v;
    },

    scrollBottom: function () {
        this.offset = Math.max(0, this.lines.length - VISIBLE);
        this.refreshView();
    },

    onSwipe: function (e) {
        var maxOff = Math.max(0, this.lines.length - VISIBLE);
        if (e.direction === 'down') {          // parmak aşağı: eski mesajlar
            this.offset = Math.max(0, this.offset - 3);
        } else if (e.direction === 'up') {     // parmak yukarı: yeni mesajlar
            this.offset = Math.min(maxOff, this.offset + 3);
        }
        this.refreshView();
    },

    onMessage: function (msg) {
        if (!msg) { return; }
        if (msg.t === 'a') {
            this.clearTimer();
            this.busy = false;
            this.status = '';
            this.addText('ai', msg.text);
        } else if (msg.t === 'err') {
            this.clearTimer();
            this.busy = false;
            this.status = msg.text || 'Hata';
        }
    },

    clearTimer: function () {
        if (this.timer) {
            clearTimeout(this.timer);
            this.timer = null;
        }
    },

    openKeyboard: function () {
        if (this.busy) { return; }
        this.mode = 'kb';
    },

    // ---------- Klavye ----------
    applyLayer: function (n) {
        this.layer = n;
        this.row1 = LAYERS[n][0];
        this.row2 = LAYERS[n][1];
        this.row3 = LAYERS[n][2];
        this.layerLabel = LAYER_LABELS[n];
    },

    toggleLayer: function () {
        this.applyLayer(this.layer === 0 ? 1 : 0);
    },

    updateDraft: function () {
        var d = this.draft;
        // sadece son 18 karakteri göster (ekrana sığsın)
        if (d.length > 18) { d = '…' + d.substring(d.length - 17); }
        this.draftView = d + '|';
    },

    press: function (ch) {
        if (this.draft.length >= 300) { return; }
        this.draft = this.draft + ch;
        this.updateDraft();
    },

    space: function () {
        if (this.draft.length === 0 || this.draft.charAt(this.draft.length - 1) === ' ') { return; }
        this.draft = this.draft + ' ';
        this.updateDraft();
    },

    del: function () {
        if (this.draft.length === 0) { return; }
        this.draft = this.draft.substring(0, this.draft.length - 1);
        this.updateDraft();
    },

    cancel: function () {
        this.mode = 'chat';
    },

    send: function () {
        var self = this;
        var text = this.draft.trim();
        if (!text || this.busy) { return; }

        this.draft = '';
        this.updateDraft();
        this.applyLayer(0);
        this.mode = 'chat';

        this.addText('user', text);
        this.busy = true;
        this.status = 'Düşünüyor...';

        var id = this.nextId;
        this.nextId = id + 1;

        bridge.send({ t: 'q', id: id, text: text }, function (errText) {
            self.clearTimer();
            self.busy = false;
            self.status = errText || 'Telefona ulaşılamadı';
        });

        this.timer = setTimeout(function () {
            if (self.busy) {
                self.busy = false;
                self.status = 'Cevap gelmedi';
            }
        }, TIMEOUT_MS);
    }
};
