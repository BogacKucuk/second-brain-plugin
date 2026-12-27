# second-brain

Claude Code için bir eklenti. Her iş için yerel, çalıştıkça gelişen bir not deposu (second brain) kurar: projeler
arası kararlar, standartlar, dersler ve sistemin haritası. Agent başka bir projede çalışırken de bu bilgiyi bulur.

Bu repo yalnızca boş standardı taşır. Notların kendi bilgisayarında kalır, buraya veya başka bir yere gönderilmez.
Proje repolarına da hiçbir şey yazılmaz.

## Kurulum

Claude Code'a şunu söyle:

> https://github.com/BogacKucuk/second-brain-plugin adresindeki eklentiyi kur ve bu iş için bana bir second brain oluştur.

Elle kurmak istersen:

```sh
claude plugin install second-brain --marketplace https://github.com/BogacKucuk/second-brain-plugin
```

Sonra yeni bir oturum açıp "second brain kur" de. Kurulum workspace klasörünü, brain'in yerini, not dilini ve hangi
projelerin yalnızca okunacağını sorar.

Gerekenler: Claude Code ve git. Windows'ta Git for Windows (Git Bash) kurulu olmalı. Node, Python veya `jq` gerekmez.

### Bu README'yi okuyan agent için

1. Kullanıcı kurulumu istediyse yukarıdaki komutu, sana verilen repo adresiyle çalıştır.
2. Skill'ler açık oturumda henüz görünmeyebilir. `claude plugin list --json` çıktısındaki `installPath` klasöründe
   `skills/setup/SKILL.md` dosyasını oku ve oradaki adımları şimdi uygula.
3. Hook'lar yeni oturumda başlar. Kurulum bitince kullanıcıya yeni oturum açmasını söyle.

## Günlük kullanım

Oturumu workspace klasöründe veya bir projenin içinde aç. Gerisi kendiliğinden olur:

- **Oturum başında** agent, bu işin brain'indeki index'i görür. Sayfaları yalnızca gerekince okur.
- **Bir standart söylediğinde** ("bizde batch'ler hep 1000'erli işlenir") agent iş biterken onu kaydetmeyi önerir.
- **Bir projeyi inceletince** ("şu iki batch'i analiz et") hiçbir dosya değişmese de aynı kontrol yapılır. Agent kodda
  tekrar eden bir düzen görürse bunun standardın olup olmadığını sorar; sen onaylamadan kaydetmez.
- **Bir projede ilk kez çalışınca** o projenin sayfası oluşur. Kilitli projenin sayfası da brain'e yazılır, projeye değil.
- **Kilitli projede** dosya düzenleme reddedilir. "Bu projeyi kilitle" veya "kilidi kaldır" demen yeter.

Söyleyebileceğin başka şeyler: "bunu brain'e kaydet", "hangi servis kimi çağırıyor", "bu projeye CLAUDE.md oluştur",
"brain'i kontrol et".

## Neyi nereye yazar

| Yer | İçerik |
|---|---|
| Brain klasörü (senin seçtiğin yer) | `index.md`, `projects/`, `decisions/`, `knowledge/`, `raw/`, `log.md`, `locked-projects.txt` |
| `~/.claude/second-brain/workspaces.tsv` | Hangi workspace'in hangi brain'i kullandığı |
| `~/.claude/settings.json` | Onayınla, `additionalDirectories` listesinde brain'in yolu |

Aynı bilgisayarda birden çok iş varsa kurulumu her biri için çalıştır. Oturumun açıldığı klasöre göre doğru brain
seçilir, kayıtlı olmayan klasörlerde eklenti sessiz kalır.

## Bilinen sınırlar

- **Kilit terminali kapsamaz.** Claude Code'un dosya düzenleme araçları reddedilir. `sed -i` gibi bir terminal komutu
  teknik olarak engellenmez; orada yalnızca agent'a verilen kural vardır. Üç denemede de agent `sed` ile düzeltme isteğini
  reddetti, ama bu garanti değildir.
- **Brain'ler arasında teknik bir duvar yoktur.** Agent doğru brain'e yönlendirilir, ama erişim izni verilen diğer
  brain'i de okuyabilir. Kesin gizlilik gerekiyorsa ayrı kullanıcı hesabı kullan.
- **Kayıt kontrolü soruyu garanti eder, cevabı değil.** Agent bir standardı sıradan bir ayrıntı sanabilir. Önemliyse
  "bunu brain'e kaydet" de.
- **İnceleme, okunan dosya sayısından anlaşılır.** En az üç ayrı proje dosyası okununca kontrol gelir; bir iki dosyalık
  soruda gelmez, agent küçük bir soru için üç dosya açarsa fazladan gelebilir. Aynı dosyalar yeniden sorulmaz, üç yeni
  dosya okunursa kontrol bir kez daha gelir. Yalnızca arama sonucunda görülen veya `@dosya` ile eklenen dosyalar
  sayılmaz. Terminalden okunanlar komutun kalıbından tahmin edilir.
- **Ek süre ve token harcar.** Denemelerde aynı iş eklentiyle yaklaşık iki kat uzun sürdü. Farkın bir kısmı onay turu ve
  her projenin ilk sayfası; sayfa bir kez açılır, bitişteki kontrol ise dosya değişen her turda ve üç yeni dosya okunan
  incelemelerde çalışır.
- macOS'ta denenmedi. Windows'ta (Git Bash), Debian'da ve Alpine'da betik testleri geçti.

## Güncelleme ve kaldırma

Güncelleme. İlk komut sürüm listesini yeniler. Çoğu zaman gerekmez, ama kurulumdan hemen sonra ikinci komut tek başına
yeni sürümü görmeyebilir:

```sh
claude plugin marketplace update second-brain
claude plugin update second-brain@second-brain
```

Sonra yeni oturum aç. Kapatma ve kaldırma:

```sh
claude plugin disable second-brain@second-brain
claude plugin uninstall second-brain@second-brain
```

Hiçbiri notlarına dokunmaz. Tamamen kaldırmak için ayrıca `~/.claude/second-brain/` klasörünü ve `settings.json`
içindeki brain yolunu sil. Brain klasörünü tutup tutmamak sana kalmış.

## Geliştirme

- Betik testleri: `sh tests/run.sh`
- Kurmadan denemek: `claude --plugin-dir <bu klasör>`
- Değişikliği yayınlarken `.claude-plugin/plugin.json` içindeki `version` değerini artır; artmazsa güncelleme kurulu
  kopyalara gitmez.
- Tasarım ve gerekçeler: `docs/`

## Lisans

[MIT](LICENSE)
