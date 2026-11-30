// =====================================================================
// AŞAMA 2: GERÇEK KÖPRÜ (Wear Engine P2P)
//
// Kullanmak için:
//   1. Huawei'den indirilen Lite Wearable Wear Engine SDK'sındaki
//      wearengine.js dosyasını MainAbility klasörüne koy
//      (bu dosyanın bir üst klasörü: ../wearengine).
//   2. pages/index/index.js içindeki import satırını şuna çevir:
//        import bridge from '../../common/bridge.wearengine.js';
//
// iPhone tarafında bir mesaj en fazla 1 KB olabiliyor. Bu yüzden telefon
// uzun cevapları parçalara bölüyor, bu dosya da parçaları birleştiriyor:
//   telefon -> saat : { t:'p', id:1, i:0, n:3, x:'parça metni' }
// Parçalar tamamlanınca index.js'e tek mesaj olarak gider: { t:'a', id, text }
// =====================================================================

import { P2pClient, Message, Builder } from '../wearengine';

// iPhone uygulamasının paket adı (project.yml içindeki PRODUCT_BUNDLE_IDENTIFIER)
var PHONE_PKG = 'com.ilirya.claudekopru';
// iOS'ta parmak izi gerçek bir sertifika değil, iki tarafta aynı metin yeterli
var PHONE_FINGERPRINT = 'claude-saat';

var p2p = null;
var listener = null;
var parts = {};   // id -> { n: toplam, got: sayı, list: [] }

function deliver(obj) {
    if (listener) { listener(obj); }
}

function handleRaw(data) {
    if (!data || data.isFileType) { return; }
    var obj;
    try {
        obj = JSON.parse(typeof data === 'string' ? data : String(data));
    } catch (e) {
        return;
    }

    if (obj.t === 'p') {
        var slot = parts[obj.id];
        if (!slot) {
            slot = { n: obj.n, got: 0, list: [] };
            parts[obj.id] = slot;
        }
        if (slot.list[obj.i] === undefined) {
            slot.list[obj.i] = obj.x;
            slot.got = slot.got + 1;
        }
        if (slot.got >= slot.n) {
            delete parts[obj.id];
            deliver({ t: 'a', id: obj.id, text: slot.list.join('') });
        }
    } else {
        deliver(obj);   // 'a' (kısa cevap) ya da 'err'
    }
}

export default {
    init: function (onMessage) {
        listener = onMessage;
        p2p = new P2pClient();
        p2p.setPeerPkgName(PHONE_PKG);
        p2p.setPeerFingerPrint(PHONE_FINGERPRINT);
        p2p.registerReceiver({
            onSuccess: function () { },
            onFailure: function () {
                deliver({ t: 'err', id: 0, text: 'Telefon dinlenemiyor' });
            },
            onReceiveMessage: function (data) {
                handleRaw(data);
            }
        });
    },

    send: function (obj, onFail) {
        if (!p2p) {
            if (onFail) { onFail('Köprü başlamadı'); }
            return;
        }
        var b = new Builder();
        b.setDescription(JSON.stringify(obj));
        var msg = new Message();
        msg.builder = b;
        p2p.send(msg, {
            onSuccess: function () { },
            onFailure: function () {
                if (onFail) { onFail('Telefona ulaşılamadı. Claude Köprü açık mı?'); }
            },
            onSendResult: function (res) { },
            onSendProgress: function (count) { }
        });
    },

    close: function () {
        if (p2p) {
            p2p.unregisterReceiver({
                onSuccess: function () { },
                onFail: function () { },
                onFailure: function () { }
            });
        }
        listener = null;
        parts = {};
    }
};
