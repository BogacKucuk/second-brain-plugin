---
name: project
description: Second brain'deki proje sayfalarını, sistem haritasını ve proje kilitlerini yönetir; istenirse projeye CLAUDE.md hazırlar. Bir projede ilk kez çalışıp veya projeyi inceleyip sayfası olmadığını gördüğünde, kullanıcı "bu projeyi tanıt", "brain'e proje ekle", "hangi servis kimi çağırıyor", "bu projeyi kilitle", "kilidi kaldır", "bu projeye CLAUDE.md oluştur" dediğinde veya iki proje arasında yeni bir çağrı eklediğinde kullan.
---

# Projeler, harita ve kilit

Brain'in yolu oturum başındaki "Second brain" bölümünde yazar. Yazmadan önce
`${CLAUDE_PLUGIN_ROOT}/references/note-rules.md` dosyasını oku.

Projelerde `CLAUDE.md` olmadığını varsay ve kullanıcı istemeden proje reposuna dosya ekleme.

## Proje sayfası: `projects/<proje>.md`

Amaç, sonraki oturumun projeyi baştan incelemeden işe başlaması. README, derleme dosyası, ayar dosyaları ve giriş
noktasından çıkar. Bütün kodu okuma; bu iş sırasında gördüklerini kullan.

Kısa tut, 30 satır çoğu projeye yeter. Kodun birkaç saniyede söylediğini (fonksiyon adları, tek dosyanın ayrıntısı, az
önce yazdığın kodun özeti) yazma; kod değişince sayfa yanlış kalır. Koddan zor anlaşılanı yaz: projenin görevi, hangi
komutun gerçekten çalıştığı, insanı yanıltan tuzaklar.

```md
---
tarih: 2026-01-31
kaynak: kredi-service
durum: doğrulanmadı
---

# kredi-service

Ne yapar, kim kullanır: iki üç cümle.

- Yol: C:/work/a/kredi-service
- Teknoloji: ...

## Komutlar
Çalıştırma ve test. Denediğinin yanına "denendi, tarih" yaz.

## Bilinmesi gerekenler
Yalnızca bu projeye ait tuzaklar ve kurallar.

## Uyulması gereken kararlar
İlgili decisions/ notlarına linkler.
```

`CLAUDE.md` varsa komutları ve kuralları kopyalama, orada olduklarını yaz. Kilit durumunu da yazma; tek yeri
`locked-projects.txt`. Sonra haritayı, `index.md`'yi ve `log.md`'yi
güncelle.

## Sistem haritası: `projects/system-map.md`

- **Projeler** tablosunda her projenin adı, bir satırlık görevi ve yolu olur.
- **Kim kimi çağırır** tablosuna yalnızca kodda gördüğün bağlantıyı yaz: REST, kuyruk, ortak veritabanı, dosya. "Kanıt"
  sütununa dosyayı yaz. Kanıtın yoksa satır ekleme.
- Birden çok projeye dokunan işte önce haritaya bak, etkilenen projeleri kullanıcıya say, sonra başla.

## Kilit: `locked-projects.txt`

Kilitli projede Claude Code'un düzenleme araçları reddedilir. Terminal komutları teknik olarak engellenmez; bu yüzden
kilitli projede dosya değiştiren komut da çalıştırma.

- **Kilitle:** projenin tam yolunu yeni satır olarak ekle.
- **Kilidi kaldır:** satırı sil. Yalnızca kullanıcı açıkça isterse yap; bir düzenleme reddedildi diye kendin kaldırma.
  İş bitince yeniden kilitlemeyi sor.

İkisi de hemen etkili olur. Değişikliği `log.md`'ye yaz.

## Kullanıcı `CLAUDE.md` isterse

Projedeki `CLAUDE.md`'yi proje sayfasından ve koddan hazırla: komutlar, kurallar, tuzaklar. Dosya repoyla
paylaşılabileceği için brain'in yolunu, brain'e linkleri ve kişisel yolları yazma. Komutları yazmadan önce dene.
Sonra sayfadaki komut ve kuralları sil, yerine "projedeki `CLAUDE.md`'de" yaz; aynı bilgi iki yerde durursa biri eskir.
Proje kilitliyse önce kullanıcıya sor.
