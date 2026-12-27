---
name: setup
description: Bir iş için yerel second brain kurar veya var olana bağlanır; not deposunu oluşturur, projeleri bulup kaydeder, kilitlenecekleri sorar. Kullanıcı "second brain kur", "brain oluştur", "bu workspace'i brain'e bağla", "set up a second brain" dediğinde, bu eklentinin repo linkini verip kurmanı istediğinde, brain klasörü taşındığında veya kurulumu onarmak istediğinde kullan.
---

# Second brain kurulumu

Kullanıcının bir işi (workspace) için boş ve yerel bir brain oluşturursun. Her işin brain'i ayrıdır. Proje repolarına
hiçbir dosya yazılmaz, çünkü repolar başkalarıyla paylaşılır, brain ise kişiseldir.

`${CLAUDE_PLUGIN_ROOT}` eklentinin klasörüdür. Bu dosyayı düz metin olarak okuyorsan ve yol yerine bu ad görünüyorsa,
dosyanın iki üst klasörünü kullan. Betikler `sh` ile çalışır; Windows'ta Git Bash gerekir.

## 1. Bilgileri topla

Kullanıcının mesajında zaten yazanı sorma. Kalanları tek tek sor ve her birinde varsayılanı öner:

- **Workspace:** işin projelerinin durduğu üst klasör. Varsayılan, oturumun açık olduğu klasör.
- **Brain'in yeri:** varsayılan `<workspace>/second-brain`. Workspace'in kendisi bir git reposuysa varsayılan, yanındaki
  `<workspace>-brain`; betik repo içine kurmayı reddeder.
- **Not dili:** varsayılan, kullanıcının seninle konuştuğu dil.

## 2. Projeleri bul

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/find-projects.sh" "<workspace>"
```

Çıktı satır başına yol, nasıl tanındığı ve README'nin başlığı ile ilk cümlesidir. Listeyi göster ve iki şey sor: hangileri kaydedilsin
(varsayılan hepsi), hangileri **kilitli** olsun? Kilitli proje yalnızca okunur; başka ekibin veya alanın projeleri
için uygundur. Kendin kilit seçme.

Projelerin içini bu aşamada inceleme. Onlarca proje olabilir; sayfaları, projede ilk kez çalışılınca oluşur.

## 3. Brain'i oluştur

```sh
sh "${CLAUDE_PLUGIN_ROOT}/scripts/brain-init.sh" "<workspace>" "<brain>" "<not dili>"
```

Betik var olan dosyaların üzerine yazmaz, bu yüzden yeniden çalıştırmak güvenlidir. Hata verirse mesajı kullanıcıya
aktar; dosyaları elle oluşturarak engeli aşma.

Sonra yalnızca yeni oluşan dosyalarda:

- Seçilen projeleri `projects/system-map.md`'nin ilk tablosuna yaz: ad, README'nin ilk cümlesinden kısa bir görev, yol.
  README yoksa "Ne yapar" sütununa `bilinmiyor` yaz, addan tahmin etme.
- Kilitli projelerin tam yolunu `locked-projects.txt`'ye ekle, satır başına bir tane. Kilidi haritaya yazma; iki yerde
  dursa kilit kalkınca biri yanlış kalırdı.
- Not dili Türkçe değilse oluşan dosyalardaki başlık ve açıklamaları o dile çevir. Dosya ve klasör adları,
  frontmatter alan adları ve `locked-projects.txt`'nin adı aynı kalır; hook'lar bunları okur.

## 4. Erişim izni

Agent brain'i her projeden okuyup yazabilsin diye brain'in yolu, Claude ayar klasöründeki `settings.json` dosyasına
eklenir (`CLAUDE_CONFIG_DIR` tanımlıysa orası, değilse `~/.claude`):

```json
{ "permissions": { "additionalDirectories": ["<brain>"] } }
```

Bu dosya kullanıcının bütün oturumlarını etkiler. Bu yüzden:

1. Dosyayı oku. Yol zaten listedeyse hiçbir şey yapma.
2. Ekleyeceğin satırı göster ve onay al. Onay yoksa atla ve elle nasıl ekleneceğini söyle.
3. Dosyanın yanına `settings.json.yedek` adıyla kopyasını al, sonra yalnızca bu yolu listeye ekle. Diğer ayarlar aynen kalır.
4. Dosya geçerli JSON değilse dokunma, kullanıcıya bildir.

Yolları `C:/work/...` gibi eğik çizgiyle yaz.

## 5. Eski talimatlarla çakışma

Aynı klasördeki `CLAUDE.md` başka bir brain'i veya not deposunu gösteriyorsa kullanıcıya söyle: agent iki farklı yer
görür. Ne yapılacağını sor, kendin değiştirme.

## 6. Bitir

Kısaca özetle: brain nerede, kaç proje kayıtlı, hangileri kilitli, ne atlandı. Şunları da söyle:

- Hook'lar **yeni oturumda** başlar. Oturum workspace klasöründe veya bir projenin içinde açılabilir.
- Brain'e elle bir şey yazmak gerekmez; "bunu brain'e kaydet" demek yeter.
- İlk commit atılmadı; istenirse atılır.

## İkinci kez çalıştırıldıysa

- Workspace zaten kayıtlıysa betik eksikleri tamamlar. Haritada olmayan yeni projeleri göster ve eklemeyi sor.
- Başka bir iş içinse aynı adımlarla ayrı bir brain kur.
- Seçilen klasörde brain zaten varsa (`index.md` var) betik ona bağlanır. Var olan notların biçimini değiştirme.
- Brain taşındıysa `workspaces.tsv` içindeki satırda yeni yolu yaz (`workspace<TAB>brain`), sonra 4. adımı uygula.
