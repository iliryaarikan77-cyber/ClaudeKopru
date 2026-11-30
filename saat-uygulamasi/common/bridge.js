// =====================================================================
// AŞAMA 1: SAHTE KÖPRÜ
// Simülatörde arayüzü test etmek için telefona hiç bağlanmadan
// sahte cevap döndürür.
//
// AŞAMA 2'de bu dosyanın içi Wear Engine (P2pClient) ile
// değiştirilecek. index.js'e hiç dokunmayacağız: o sadece
// init / send / close fonksiyonlarını biliyor.
//
// Mesaj biçimi (telefonla aynı olacak):
//   saat -> telefon : { t: 'q',   id: 1, text: 'soru' }
//   telefon -> saat : { t: 'a',   id: 1, text: 'cevap' }
//   telefon -> saat : { t: 'err', id: 1, text: 'hata açıklaması' }
// =====================================================================

var listener = null;

export default {
    init: function (onMessage) {
        listener = onMessage;
    },

    send: function (obj, onFail) {
        setTimeout(function () {
            if (!listener) { return; }
            listener({
                t: 'a',
                id: obj.id,
                text: 'Test cevabı: "' + obj.text + '" mesajını aldım. ' +
                      "Gerçek Claude bağlantısı Aşama 2'de gelecek."
            });
        }, 1200);
    },

    close: function () {
        listener = null;
    }
};
