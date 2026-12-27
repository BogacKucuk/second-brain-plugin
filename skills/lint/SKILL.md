---
name: lint
description: Second brain'in sağlık kontrolünü yapar; index'te olmayan notları, kırık linkleri, taşınmış projeleri, çelişen, eskimiş veya onay bekleyen bilgileri bulur. Kullanıcı "brain'i kontrol et", "brain temizliği", "notlar güncel mi", "brain çalışıyor mu" dediğinde kullan.
---

# Brain kontrolü

Önce yalnızca raporla. Kullanıcı onaylamadan hiçbir notu değiştirme veya silme. Brain'in yolu oturum başındaki
"Second brain" bölümünde yazar; bölüm yoksa hook çalışmıyordur, bunu ilk bulgu olarak bildir ve yolu Claude ayar
klasöründeki `second-brain/workspaces.tsv` dosyasından bul.

1. `projects/`, `decisions/` ve `knowledge/` altındaki her notun `index.md`'de satırı var mı? Satır, notun ne zaman
   okunacağını söylüyor mu?
2. `index.md` ve notlardaki göreli linklerin hedefi duruyor mu?
3. Haritadaki ve `locked-projects.txt`'deki yollar hâlâ var mı? Workspace'te haritada olmayan proje var mı?
   (`sh "${CLAUDE_PLUGIN_ROOT}/scripts/find-projects.sh" "<workspace>"`)
4. Aynı konuyu anlatan veya birbiriyle çelişen notlar var mı?
5. `doğrulanmadı` durumunda kalan, kullanıcının bir cümleyle onaylayabileceği notlar hangileri?
6. Altı aydan eski olup sürüme veya araca bağlı bilgi içeren notlar hangileri?
7. Notlarda şifre, token veya müşteri verisi var mı?
8. `index.md` 8.000 bayta yaklaşıyor mu? Aşınca oturum başında içeriği değil yalnızca yolu verilir.

Bulguları önem sırasıyla listele; her birine dosya adını ve önerdiğin düzeltmeyi yaz. Sorun yoksa bunu tek cümleyle
söyle. Onaylanan düzeltmelerden sonra `log.md`'ye `bakım` satırı ekle.
