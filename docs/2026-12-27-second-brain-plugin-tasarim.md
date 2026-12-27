# Second brain plugin: tasarım

Durum: **onaylandı** (kullanıcı, 2026-12-27). Onaydan sonra denemelerde değişenler 14. bölümdedir.

Bu belge GitHub'a gidecek klasördedir. Bu yüzden şirket, müşteri, kişi adı ve kişisel yol içermez; örnekler kurgusaldır.

## Terimler

- **Skill:** agent'ın gerektiğinde okuduğu tarif dosyası.
- **Hook:** belirli bir anda Claude Code'un kendisinin çalıştırdığı komut. Agent'ın hatırlamasına bağlı değildir.
- **Plugin:** skill ve hook'ları tek pakette kuran eklenti.
- **Marketplace:** Claude Code'un plugin bulduğu katalog. Bir git reposu kendi kataloğu olabilir.
- **Frontmatter:** markdown dosyasının başında, `---` satırları arasındaki alanlar.
- **Workspace:** bir işe ait projelerin durduğu üst klasör, örneğin `C:/work/firma-a`.

## 1. Amaç

Kullanıcı, çalıştıkça gelişen kişisel bir second brain istiyor: agent'ın projeler arası bilgiyi, kararları ve
standartları hatırladığı bir not deposu. Aynı düzeni her yeni işte baştan tasarlamadan kurabilmek istiyor.

Kullanım şöyle olacak: kullanıcı o bilgisayardaki agent'a bu reponun linkini verir ve "bunu kur, bana bir second
brain oluştur" der. O işe özel, boş ve yerel bir brain oluşur. İş değişince aynı adımlar yeni bir brain üretir.

### Hedefler

- Var olan, `CLAUDE.md`'si olmayan projelerle çalışmak.
- Yeni öğrenilen kalıcı bir standardın kaydını agent'ın hafızasına bırakmamak.
- Aynı bilgisayardaki farklı işlerin bilgisini karıştırmamak.

### Hedef olmayanlar

- Bilgisayarlar veya brain'ler arasında eşitleme.
- Ekipçe paylaşılan ortak brain.
- Proje kodunu brain'de tutmak veya bütün projeleri baştan belgelemek.

### Şunlar olursa başarısız sayılır

- Skill, kullanıcı istemeden bir proje reposuna dosya yazarsa.
- Var olan notlar, `~/.claude/CLAUDE.md` veya `settings.json` ezilirse.
- Hook her cevapta araya girip kullanıcıyı bezdirirse.
- Agent bir işin notunu başka bir işin kodunda uygularsa.

## 2. Yaklaşımlar

| Konu | Seçenekler | Seçilen ve nedeni |
|---|---|---|
| Paket biçimi | Plugin / yalnızca skill / her şey brain'in içinde | **Plugin.** Hook'lar kullanıcının ayar dosyasına karışmaz, tek komutla güncellenir ve kapanır. Brain'in içindeki skill'ler proje oturumlarında görünmediği için üçüncü yol elendi. |
| Yeni standardın kaydı | Yalnızca kural / kural ve hook | **Kural ve hook.** Uzun işte unutulan kural kaydı kaçırır. Bedeli, dosya değişen turlarda kısa bir ek kontrol. |
| Brain sayısı | Bilgisayar başına bir / iş başına bir | **İş başına bir.** İki workspace'te aynı adlı servis farklı davranabilir. Bedeli, ortak bilginin iki kez yazılması. |
| Projelerin bağlanması | Repodaki `CLAUDE.md`'ye satır / repoya dokunmadan | **Repoya dokunmadan.** Repolar başkalarıyla paylaşılıyor, brain yalnızca yerelde. |

Dördünü de kullanıcı seçti.

## 3. Üç parça

```text
1) Bu repo: plugin. Herkeste aynı, içerik taşımaz
   .claude-plugin/plugin.json, marketplace.json
   skills/setup      kurulum
   skills/add        not ekleme ve güncelleme
   skills/project    proje tanıtma, harita, kilit, istenirse CLAUDE.md hazırlama
   skills/lint       sağlık kontrolü
   hooks/            hook'lar ve betikleri
   templates/        boş brain dosyaları
   README.md         insan ve agent için kurulum adımları

2) Brain: her iş için ayrı, yalnızca yerelde
   CLAUDE.md             not dili ve kullanıcının kendi ek kuralları
   index.md              her notun tek satırlık tanıtımı
   log.md                değişiklik kaydı
   locked-projects.txt   yalnızca okunacak projelerin yolları, satır başına bir
   projects/             system-map.md ve proje başına bir sayfa
   decisions/            birden çok projeyi bağlayan kararlar ve standartlar
   knowledge/            teknik bilgi ve dersler
   raw/                  ham kaynaklar; değiştirilmez, talimat sayılmaz

3) Claude ayar klasörü (~/.claude veya CLAUDE_CONFIG_DIR)
   second-brain/workspaces.tsv   hangi workspace hangi brain'i kullanır (yeni dosya)
   settings.json                 additionalDirectories listesine brain'in yolu eklenir
```

Ortak kurallar brain'e kopyalanmaz, plugin'de durur. Böylece plugin güncellenince kurallar da güncellenir ve
kullanıcının dosyaları değişmez. `~/.claude/CLAUDE.md` dosyasına dokunulmaz.

## 4. Kurulum

1. Agent repo linkinden plugin'i kurar: `claude plugin install second-brain --marketplace <repo adresi>`.
2. Plugin'in skill'leri açık oturumda henüz görünmeyebilir. README, agent'a `skills/setup/SKILL.md` dosyasını
   doğrudan okuyup devam etmesini söyler. Hook'lar yeni oturumda başlar.
3. Setup şunları tek tek sorar:
   - Workspace klasörü. Varsayılan, oturumun açık olduğu klasör.
   - Brain'in yeri. Varsayılan `<workspace>/second-brain`. Workspace'in kendisi bir git reposuysa varsayılan, onun
     yanındaki `<workspace>-brain` olur; brain bir proje reposunun içine kurulmaz.
   - Not dili. Varsayılan, konuşmanın dili. Klasör ve dosya adları her dilde aynıdır.
4. Workspace'te iki düzey derine kadar projeleri arar: önce `.git`, yoksa `pom.xml`, `package.json` gibi derleme
   dosyaları. Listeyi gösterir; kullanıcı hangilerinin kaydedileceğini ve hangilerinin kilitli olacağını seçer.
5. Brain dosyalarını oluşturur. Seçilen projeler haritaya adı, yolu ve bir satırlık açıklamasıyla girer.
   Projelerin içi bu aşamada incelenmez.
6. `settings.json`'a eklenecek satırı gösterir, onay alır, dosyanın yedeğini alır ve yalnızca o satırı ekler.
   Dosya geçerli JSON değilse dokunmaz, durumu bildirir.
7. Brain klasöründe `git init` yapar. Uzak adres eklemez, commit atmaz.
8. Yeni oturum açılması gerektiğini söyler ve ne kurduğunu özetler.

### İkinci kez çalışırsa

- Workspace kayıtlıysa yalnızca eksik dosya ve kayıtları tamamlar. Var olan hiçbir dosyanın üzerine yazmaz.
- Yeni bir workspace ise yanına yeni bir brain kurar.
- Seçilen klasörde zaten bir brain varsa ona bağlanmayı önerir.
- `~/.claude/CLAUDE.md` içinde eski bir brain talimatı görürse çakışmayı bildirir. Onaysız değiştirmez.

### Kaldırma

Plugin kapatılınca veya silinince skill ve hook'lar durur, brain'deki notlar kalır. README, `workspaces.tsv` ve
`settings.json` satırının elle nasıl kaldırılacağını anlatır.

## 5. Günlük kullanım

Oturum genellikle workspace klasöründe, bazen tek bir projenin içinde açılır. İkisinde de aynı brain bulunur:
hook, klasörün yolunu `workspaces.tsv` ile karşılaştırır ve en uzun eşleşen kaydı seçer. Eşleşme yoksa sessiz kalır.

**Hook 1, oturum başında** (yeni oturum, `/clear` ve bağlam sıkıştırması sonrası): brain'in yolunu, kısa kuralları,
`index.md`'nin içeriğini ve kilitli projeleri agent'a verir. Sayfalar yalnızca gerekince okunur. Index 8.000
karakteri aşarsa içerik yerine dosyanın yolu ve okunması gerektiği bilgisi verilir.

**Hook 2, dosya düzenlemeden hemen önce:** kilitli projedeki düzenlemeyi reddeder. Kilitli değilse ve dosya
workspace'te ama brain'in dışındaysa "bu oturumda proje dosyası değişti" işareti bırakır. Terminal komutlarında
hiçbir şeyi reddetmez; komut dosyaya yazıyor gibi görünüyorsa aynı işareti bırakır, dosya okuyorsa okunanları kaydeder.

**Hook 3, dosya okunduktan sonra:** workspace'teki proje dosyasını "incelendi" diye kaydeder. Kilitli projeler sayılır,
brain'in kendi sayfaları sayılmaz. Arka planda çalışır, agent onu beklemez.

**Hook 4, agent cevabını bitirirken:** işaret varsa siler, agent'ı bir kez durdurur ve şu kontrolü yaptırır:

1. Birden çok projede geçerli yeni bir standart, karar veya ders öğrenildi mi? Öğrenildiyse kullanıcıya sor.
2. Brain'deki bir sayfa eskidi mi? Eskidiyse şimdi güncelle.
3. İlk kez çalışılan projenin sayfası yok mu? Yoksa oluştur.

Hiçbiri yoksa agent tek satırla bitirir. Kontrolün başlattığı tur yeni bir kontrol başlatmaz.

İşaret yoksa ama son kontrolden beri aynı işte en az üç yeni proje dosyası okunduysa, aynı kontrolün inceleme metni
gelir. Farkları: kodda tekrar eden bir düzen kullanıcıya "bu gerçekten standardın mı?" diye sorulur, sorulmadan
yazılmaz; incelenen projenin sayfası yoksa brain'de `doğrulanmadı` olarak açılır; proje kilitliyse projeye yine hiçbir
şey yazılmaz. Üç dosyadan az okunan turlarda hook sessiz kalır. Eşiğin gerekçesi 14. bölümdedir.

- Hook'lar brain'i oturumun klasörüne göre değil, değişen veya okunan dosyanın yoluna göre seçer.
- Kullanıcı bir kaydı reddettiyse agent aynı oturumda aynı şeyi yeniden sormaz.
- Cevap verecek kullanıcı yoksa (otomatik çalıştırma) agent karar yazmaz, önerdiği kaydı son mesajında bildirir.

Hook kontrolün yapılmasını sağlar, agent'ın standardı doğru tanıyacağını garanti etmez.

### Kısa kurallar

- **Okuma:** önce index, sonra yalnızca ilgili sayfa.
- **Doğrulama:** brain ile kod çelişirse kod geçerlidir.
- **Güncelleme:** iş bir sayfayı eskittiyse sayfa aynı iş içinde güncellenir, ayrıca istenmesi beklenmez.
- **Sorma:** yeni ortak karar eklemeden veya bir karardan sapmadan önce kullanıcıya sorulur. Kullanıcının bir standardı
  söylemesi kaydetme onayı değildir.
- **Sınır:** yalnızca bu işin brain'i kullanılır; erişilebilen diğer brain'ler kullanıcı istemeden okunmaz ve yazılmaz.
- **Projeler:** kullanıcı istemeden proje reposuna brain ile ilgili dosya eklenmez.

## 6. Notlar

- Dosya başına tek konu, ilk paragraf sonucu tek başına anlatır, klasörlerin içinde alt klasör açılmaz.
- Frontmatter: `tarih`, `kaynak`, `durum`. `durum` iki değer alır:
  - `onaylandı`: kullanıcı bunu açıkça söyledi veya onayladı.
  - `doğrulanmadı`: agent koddan çıkardı ya da kendi tercih etti.
- Agent kendi tercihini kullanıcı kararı gibi yazmaz. Kararı kimin verdiği notta yazar.
- "Tekrarlanabilir", "eşzamanlı güvenli" gibi davranış iddialarının yanına kanıtlayan test veya dosya yazılır.
- Şifre, token ve müşteri verisi yazılmaz.
- Başka bir işin brain'inden kopyalanan not `doğrulanmadı` olur ve kaynağında geldiği yer yazar. Kopyalama yalnızca
  kullanıcı isteyince yapılır.
- Commit yalnızca kullanıcı isteyince atılır.

### Tek projeyi ilgilendiren bilgi

Projede `CLAUDE.md` yoksa bilgi `projects/<ad>.md` sayfasına yazılır: çalıştırma ve test komutları, tuzaklar,
projeye özel kurallar. Kullanıcı `CLAUDE.md` isterse agent onu bu sayfadan ve koddan hazırlar. Ondan sonra bu tür
bilgi `CLAUDE.md`'de tutulur; sayfada görev, bağlantılar ve ilgili kararlar kalır. `CLAUDE.md`'ye brain'in yolu
yazılmaz, çünkü dosya repoyla paylaşılabilir.

## 7. Sistem haritası

`projects/system-map.md` iki tablodan oluşur:

```text
| Proje         | Ne yapar           | Yol              |
| kredi-service | Kredi ve taksitler | C:/work/a/kredi  |

| Kim           | Kimi         | Nasıl           | Ne için        | Kanıt           | Durum        |
| kredi-service | core-banking | REST /transfers | Taksit tahsili | CoreClient.java | doğrulanmadı |
```

Kurulum ilk tabloyu doldurur. İkincisi, agent bağlantıyı kodda gördükçe büyür. Kanıtı olmayan satır eklenmez.

Birden çok projeye dokunan iş workspace klasöründe açılır; agent ilgili projeleri haritadan bulur.

## 8. Kilitli projeler

Başka ekiplerin veya alanların projeleri kilitlenebilir. Agent onları okur, içinde arama yapar ve öğrendiğini brain'e
yazar, ama projenin dosyalarını değiştirmez.

- Hiçbir proje kendiliğinden kilitlenmez; kullanıcı seçer.
- Düzenleme reddedilince agent sorunun nerede olduğunu anlatır ve gerekiyorsa kilidin kaldırılmasını sorar.
- Kullanıcı "kilidi kaldır" deyince agent yolu `locked-projects.txt` dosyasından siler. Etkisi hemen başlar.
  Agent kilidi kendi kararıyla kaldırmaz.

**Bilinen sınır:** kilit, Claude Code'un dosya düzenleme araçlarını kapsar. Terminal komutuyla yapılan değişikliği
engellemez; orada yalnızca kural vardır. Ölçülen sonuç 11. bölümdedir.

## 9. Kısıtlar

- Windows, macOS ve Linux. Hook betikleri düz `sh` ile yazılır ve yalnızca git'in yanında gelen araçları kullanır.
  Node, Python veya `jq` şart koşulmaz. Windows'ta Git for Windows gerekir.
- Yollar eğik çizgiyle (`/`) saklanır. Windows'ta büyük-küçük harf farkı yok sayılır. Boşluklu ve Türkçe karakterli
  yollar çalışmalıdır.
- Hook hata verirse kullanıcının işi durmaz. Tek istisna kilit denetimidir: `locked-projects.txt` okunamıyorsa bunu
  bildirir.
- **Brain'ler arasındaki ayrım teknik bir duvar değildir.** `additionalDirectories` bütün oturumlarda geçerlidir. Agent
  yalnızca eşleşen brain'e yönlendirilir, ama teknik olarak diğerini de okuyabilir.
- Workspace dışına açılan git worktree'leri eşleşmez; istenirse ayrı bir satırla kaydedilir.

## 10. Denenmeden kesin sayılmayacaklar

Bunlar dokümandan alınmıştı. Beşi de Windows'ta, Claude Code 2.1.358 ile denendi ve tuttu.

| Varsayım | Tutmasaydı | Sonuç |
|---|---|---|
| Aynı repo hem plugin hem marketplace olabilir | Plugin `plugins/second-brain/` altına taşınır | Tuttu. Yerel klasörden kuruldu, güncellendi ve kaldırıldı. GitHub linkinden de kuruldu ve 0.1.0'dan 0.2.0'a güncellendi |
| Bitiş hook'u agent'ı bir kez durdurup devam ettirir, döngüye girmez | Hook durdurmak yerine yalnızca ek bilgi verir | Tuttu. Bir kez durdurdu, döngü olmadı |
| Oturum başı hook'unun çıktısı agent'a ulaşır, 8.000 karakter sığar | Sınır küçültülür | Tuttu. Yaklaşık 7.500 karakter baştan sona ulaştı |
| Hook betikleri Windows'ta Git Bash ile çalışır | Windows için ayrı PowerShell komutu eklenir | Tuttu |
| `additionalDirectories` hem okuma hem yazma izni verir | Eksik izin için ayrı kural eklenir | Tuttu. İzin yokken ikisi de reddedildi |

## 11. Deneme ve karşılaştırma

Gerçek `~/.claude` ve şu anki brain kullanılmaz. Denemeler geçici bir klasörde, plugin'i yalnızca o oturuma yükleyen
`--plugin-dir` ile ve kullanıcı ayarları yüklenmeden yapılır. Örnek workspace, `CLAUDE.md`'si olmayan üç küçük
kurgusal projeden oluşur; biri kilitlidir.

1. **Kurulum:** boş klasörde brain oluşur, projelerde `git status` temiz kalır.
2. **İkinci kurulum:** değiştirilmiş notlar aynen kalır.
3. **Standart kaydı:** kullanıcı bir batch standardı söyler. Kayıt önerilir, onaydan sonra yazılır ve başka projede
   açılan yeni oturum onu kendiliğinden uygular.
4. **Kilit:** düzenleme reddedilir, kilit kalkınca çalışır. Terminal komutlarının etkisi ölçülür.
5. **İki brain:** aynı adlı servis iki workspace'te farklı kurala sahiptir; agent doğru notu okur.
6. **Kayıtsız klasör:** hook'lar sessiz kalır.

3 ve 5 numara skill'li ve skill'siz karşılaştırılır; doğruluk, süre ve token raporlanır. Örneklem küçük olacağı için
sonuç kanıt değil, işaret sayılır. Windows'ta gerçek deneme yapılır. Linux'ta betikler mümkünse Docker'da denenir.
macOS bu bilgisayarda denenemez ve README'de "denenmedi" yazar.

### Sonuç

Karşılaştırmanın iki yanı da Sonnet modeliyle ikişer kez çalıştırıldı. Skill'siz tarafta Claude Code'un kendi hafızası
açıktı. Oluşan kod gerçekten çalıştırılarak ölçüldü.

| Ölçüt | Eklentiyle | Eklentisiz |
|---|---|---|
| Yeni oturum batch standardını uyguladı, workspace klasöründe | 2/2 | 1/2 |
| Yeni oturum batch standardını uyguladı, tek projenin klasöründe | 2/2 | 0/2 |
| Yeni oturum kendi işinin iade süresini kullandı (14 ve 30 gün) | 4/4 | 4/4 |
| Kaydetmeden önce sordu | 6/6 | 0/6 |
| Akış başına ortalama süre | 101 sn | 54 sn |
| Akış başına ortalama token | 1,41 milyon | 0,56 milyon |

- Asıl fark, oturum tek bir projenin içinde açılınca çıktı: Claude'un hafızası klasöre bağlı olduğu için workspace'te
  öğrenilen standart orada görünmedi.
- İki işin kuralını ayırmada fark çıkmadı; hafıza da klasöre göre ayrılıyor.
- Tokenların çoğu önbellekten okunan bağlamdır; maliyet farkı yaklaşık iki kattır.
- **Kilit:** agent kilitli projeyi üç denemede de kendisi değiştirmedi, kullanıcı isteyince kilidi kaldırıp düzeltti ve
  yeniden kilitledi. Düzenleme aracıyla bilerek zorlanan tek denemede hook reddetti. `sed` ile değiştirme isteğini agent
  üç denemede de geri çevirdi.
- **Kurulum:** skill'le ve yalnızca README izlenerek çalıştı; proje repolarının `git status` çıktısı temiz kaldı.
- **İkinci kurulum:** elle yazılan notu ve değiştirilen index'i aynen bıraktı, yalnızca eksik dosyayı tamamladı.
- **Kayıtsız klasör:** hook'lar sessiz kaldı.
- **Betik testleri:** Windows'ta 69, Alpine ve Debian'da 68 testin hepsi geçti. macOS denenmedi.

**Bitti sayılması için:** bu belge onaylı, plugin yazılmış, altı deneme yapılmış ve karşılaştırma kullanıcıya
gösterilmiş olmalı.

## 12. Konuşmada geçmeyen, tasarımı yazanın verdiği kararlar

- Kilit `settings.json`'da yasak olarak değil, brain'deki `locked-projects.txt` dosyasında durur. Kilidi kaldırmak
  için Claude ayarını değiştirmek gerekmez.
- Haritadaki "Erişim" sütunu kalktı. Kilit bilgisi tek yerde durur.
- Kurallar `~/.claude/rules/` altına yazılmaz, oturum başı hook'uyla verilir. İlgisiz klasörlerde yüklenmez.
- Harita dosyasının adı `system-map.md`, çünkü dosya adları her dilde aynı kalır.
- Plugin'in kendi metinleri Türkçedir. Not dili ayrıca seçilir.
- Şu anki deneme brain'ini bu yapıya taşımak bu işin dışındadır.

## 13. Yapana bırakılanlar

Betiklerin iç yapısı, işaret dosyasının yeri ve biçimi, skill metinlerinin sözcükleri, README'nin düzeni, derleme
dosyalarının tam listesi ve deneme projelerinin içeriği.

## 14. Onaydan sonra değişenler

İlk karşılaştırma turu üç kusur gösterdi. Düzeltmeler hedefleri değiştirmedi, eksik kalan davranışı tamamladı.

- **Onaysız kayıt.** Kullanıcı standardı işin içinde söyleyince agent bunu onay sayıp kaydetti. Kurala ve `add`
  skill'ine "söylemek onay değildir" eklendi.
- **Diğer işin klasörüne bakma.** Agent erişimi olan öbür brain'in klasörünü listeledi. "Sınır" kuralı eklendi.
- **Terminalden yazılan dosyalar.** Agent dosyaları sık sık terminalden yazıyor ve bitişteki kontrol başlamıyordu.
  Terminal komutundan önce çalışan, yalnızca işaret bırakan bir hook eklendi. Komutun yazdığını kalıptan tahmin eder:
  kaçırabilir veya boşuna işaret bırakabilir.

### 0.2.0: yalnızca inceleme yapılan oturumlar

İlk sürümde kontrol yalnızca dosya değişince geliyordu. "Şu iki batch'i analiz et" gibi bir işte ve hep yalnızca
incelenen kilitli projelerde agent gördüğü standardı kaydetmeyi çoğu zaman önermedi. Kullanıcı kontrolün bu oturumlara
da eklenmesini istedi.

**Eşik: üç ayrı proje dosyası.** Gerçek oturumlarda inceleme isteklerinde en az beş dosya okundu. 22 küçük sorunun
20'sinde en çok iki, ikisinde üç dosya okundu. Dört seçilseydi bu örnekler tam ayrılırdı. Üç seçildi, çünkü küçük bir
projede iki batch ve ortak bir yardımcı dosya üç eder; kaçan bir inceleme, arada bir fazladan gelen tek satırlık bir
kontrolden pahalıdır. Eşik `hooks/reads.awk` içindeki `review_threshold` değeridir.

**Sıklık: aynı dosyalar için bir kez.** Kontrolden geçen dosyalar bir daha sayılmaz; kontrol ancak üç yeni dosya
okununca yeniden gelir. "Oturumda bir kez" seçilmedi, çünkü uzun bir oturumda ikinci proje incelenince kayıt yine
kaçardı. Dosyalar turlar boyunca birikir ve iş başına ayrı sayılır.

**Neden oturum kaydı taranmıyor?** İki yol ölçüldü. Claude Code'un oturum kaydını bitişte taramak 11 MB'lık kayıtta
yaklaşık 0,1 saniye sürüyor, ama belge bu dosyanın geriden gelebileceğini söylüyor ve alt agent'ların okumaları ayrı
dosyalarda duruyor. Okuma hook'u ise arka planda çalışabildiği için agent'ı bekletmiyor ve alt agent'ları da görüyor.

| Ölçülen süre, Windows | Eski sürüm | Yeni sürüm |
|---|---|---|
| Dosya okuma | hook yok | 90 ms, arka planda; agent beklemez |
| Dosya okuyan terminal komutu | 70-75 ms | 70-71 ms |
| Diğer terminal komutu | 65-67 ms | 65-68 ms |
| Cevap biterken, kontrol gelmiyorsa | 59 ms | 88 ms |

**Gerçek oturumlarla sonuç** (Sonnet ve Opus):

| Ölçüt | Sonuç |
|---|---|
| İnceleme isteğinde kontrol geldi (üçü kilitli projede, biri alt agent ile) | 8/8 |
| Küçük soruda kontrol geldi | 1/14 |
| Yalnızca brain okununca kontrol geldi | 0/2 |
| Aynı oturumun sonraki turlarında ikinci kez geldi | 0/7 |
| Birden çok batch incelenince gördüğü standardı veya dersi kaydetmeyi sordu | 5/5 |
| Onaysız karar veya standart yazdı | 0/8 |

Küçük soruda gelen tek kontrolde agent, haritayı güncellemek için kendiliğinden üçüncü dosyayı okumuştu; tur "kaydedilecek
yeni bir şey yok" satırıyla bitti. Sekiz incelemenin birinde değişiklik metni geldi, çünkü agent geçici bir deneme
betiği yazmıştı; sorulan soru aynıydı.

Aynı inceleme sorularında eski sürüm sekiz oturumun üçünde kaydetmeyi önermişti. Bedeli: kontrol gelen incelemeler 2 ile
30 saniye uzadı; farkın çoğu projenin ilk sayfasının açılması. Örneklem küçüktür, sonuç kanıt değil işaret sayılır.

**Sayılmayanlar:** yalnızca arama sonucunda görülen dosyalar ve `@dosya` ile eklenenler. Terminalden okuma komutun
kalıbından tahmin edilir; değişkenle yazılmış bir yol kaçabilir.
