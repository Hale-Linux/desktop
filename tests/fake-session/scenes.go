package main

import (
	"fmt"
	"strings"
	"time"
)

var scenes map[string]func(*stage)

func init() {
	scenes = map[string]func(*stage){
		"idle":  func(*stage) {},
		"empty": func(s *stage) { s.events = nil },
		// bus.go lets it go on
		"download": func(s *stage) {
			s.events = append([]event{{ID: "E0", Time: time.Now().UnixMilli(), Actor: "user", UID: 1000, Tool: "sys_package_env", Action: "bootc_upgrade",
				Title: both{"Sistem güncelleniyor", "Updating the system"}, Detail: both{"Sürüm 0.3 indiriliyor.", "Downloading version 0.3."},
				State: "running", Undo: "no", Progress: &progress{Part: 0.1, Total: 412e6}}}, s.events...)
		},
		// something that is not Memo, whatever it is called
		"stranger": func(s *stage) {
			s.pending = 1
			s.events = append([]event{
				{ID: "E0", Time: time.Now().UnixMilli(), Actor: "user", UID: 1000, Tool: "sys_network_security", Action: "firewall_add_port",
					Title: both{"8080 kapısı açılacak", "Port 8080 will be opened"}, Detail: both{"Onayını bekliyor.", "Waiting for you."},
					State: "waiting", Undo: "no", Asked: &asked{Who: "Memo", Path: "/home/deniz/.cache/guncelle/Memo"}},
				{ID: "E00", Time: time.Now().Add(-time.Minute).UnixMilli(), Actor: "user", UID: 1000, Tool: "sys_btrfs_snapshot", Action: "create",
					Title: both{"Geri dönüş noktası oluşturuldu", "Restore point made"}, Detail: both{"Ev klasörünün şu anki hâli.", "Your home folder as it is now."},
					State: "done", Undo: "yes", Asked: &asked{Who: "Kup", Known: true}},
			}, s.events...)
		},
		// nine things of one day, and one of them tells more than anybody wants to read
		"morning": func(s *stage) {
			s.events = nil
			for i := range 9 {
				one := event{ID: fmt.Sprintf("M%d", i+1), Time: time.Now().Add(-time.Duration(i) * time.Second).UnixMilli(), Actor: "memo", UID: 1000,
					Title: both{"Kablosuz kartın güç tasarrufu kapatıldı", "Wireless power saving turned off"}, Detail: both{"Onayınla yapıldı.", "Done with your approval."}, State: "done", Undo: "yes"}
				if i == 4 {
					long := strings.Repeat("uzunbirsöz", 40)
					one.Detail, one.State = both{long, long}, "failed"
				}
				s.events = append(s.events, one)
			}
		},
		"unconfigured": func(s *stage) {
			s.state, s.ready, s.configured = "off", false, false
			s.word, s.detail = both{"Kapalı", "Off"}, both{"Yardımcının ayarı yapılmadı", "The assistant is not set up yet"}
		},
		// and its window does not come either
		"shut": func(s *stage) {
			s.state, s.ready, s.configured, s.shut = "off", false, false, true
			s.word, s.detail = both{"Kapalı", "Off"}, both{"Yardımcının ayarı yapılmadı", "The assistant is not set up yet"}
		},
		"off": func(s *stage) {
			s.state, s.ready = "off", false
			s.word, s.detail = both{"Kapalı", "Off"}, both{"Yardımcı kurulu değil", "The assistant is not installed"}
		},
		"working": func(s *stage) {
			s.state, s.word = "working", both{"Bakıyor", "Looking"}
			s.detail = both{"çevredeki ağlara", "at the networks nearby"}
			s.step, s.steps, s.since = 4, 5, time.Now().UnixMilli()
			s.current = wifi(s.lang, 3)
		},
		"stopped": func(s *stage) {
			s.current = wifi(s.lang, 2)
			s.current.State, s.current.Steps[2].State = "cancelled", "done"
			s.current.Answer = both{"Durduruldu", "Stopped"}.in(s.lang)
		},
		// a question that is answered inside the session, not on the screen of the system
		"asking": func(s *stage) {
			s.state, s.word = "waiting", both{"Onayını bekliyor", "Waiting for you"}
			s.current = &request{ID: "R8", Chat: "C1", Ask: both{"indirilenlerdeki eski kurulum dosyalarını sil", "delete the old installers in downloads"}.in(s.lang), State: "waiting",
				Steps: []step{{Name: both{"Klasöre baktı", "Looked in a folder"}.in(s.lang), Found: both{"14 kurulum dosyası var, en eskisi geçen yıldan.", "14 installers, the oldest from last year."}.in(s.lang), State: "done"}},
				Pending: &proposal{ID: "P2", Where: "here", Title: both{"14 dosya çöp kutusuna taşınsın mı?", "Move 14 files to the trash?"}.in(s.lang),
					Text: both{"Toplam 2,1 GB. Çöp kutusunu boşaltana kadar geri alabilirsin.", "2.1 GB in all. You can get them back until you empty the trash."}.in(s.lang)}}
		},
		// a question of Memo that did not begin in the field: in its window, or by a routine
		"elsewhere": func(s *stage) {
			s.state, s.word = "waiting", both{"Onayını bekliyor", "Waiting for you"}
			s.detail = both{"Memo bir şey soruyor", "Memo has a question"}
		},
		"allowed": func(s *stage) {
			scenes["asking"](s)
			s.state, s.word = "idle", both{"Hazır", "Ready"}
			s.current.State, s.current.Pending, s.current.Chat = "done", nil, ""
			s.current.Steps = append(s.current.Steps, step{Name: both{"Dosyaları taşıdı", "Moved the files"}.in(s.lang), Found: both{"14 dosya çöp kutusunda.", "14 files are in the trash."}.in(s.lang), State: "done"})
			s.current.Answer = both{"Eski kurulum dosyalarını çöp kutusuna taşıdım, 2,1 GB yer açıldı.", "I moved the old installers to the trash, that frees 2.1 GB."}.in(s.lang)
		},
		"waiting": func(s *stage) {
			s.state, s.word = "waiting", both{"Onayını bekliyor", "Waiting for you"}
			s.pending = 1
			s.current = wifi(s.lang, 4)
			s.current.State = "waiting"
			s.current.Pending = &proposal{
				ID:    "P1",
				Where: "approval",
				Title: both{"Memo, kartın güç tasarrufunu kapatmayı öneriyor", "Memo suggests turning off the card’s power saving"}.in(s.lang),
				Text: both{"Bir ayar dosyası eklenir, bağlantı birkaç saniye kesilip geri gelir. Pil biraz daha çabuk biter. Sonradan geri alınabilir.",
					"One settings file is added and the connection drops for a few seconds. The battery drains a little faster. It can be undone later."}.in(s.lang),
			}
		},
		"done": func(s *stage) {
			s.since = time.Now().Add(-time.Minute).UnixMilli()
			s.current = wifi(s.lang, 4)
			s.current.State = "done"
			s.current.Answer = both{
				"Kartın güç tasarrufunu kapattım. **O zamandan beri kopmadı**, sinyal −48 dBm.\n\nPil akşama kadar biraz daha çabuk bitebilir. Yolculukta `Pil tasarrufu` açılırsa ayar kendiliğinden geri gelir.",
				"I turned off the card’s power saving. **It has not dropped since**, the signal is −48 dBm.\n\nThe battery may drain a little faster. When `Power saver` is on, the setting returns by itself."}.in(s.lang)
			s.events = append([]event{{ID: "E0", Time: time.Now().UnixMilli(), Actor: "memo", UID: 1000, Tool: "sys_network_security", Action: "powersave",
				Title:  both{"Kablosuz kartın güç tasarrufu kapatıldı", "Power saving of the wireless card turned off"},
				Detail: both{"Onayınla yapıldı.", "Done with your approval."}, State: "done", Undo: "yes", Reason: s.current.Ask}}, s.events...)
		},
		"answer": func(s *stage) {
			s.since = time.Now().Add(-time.Minute).UnixMilli()
			s.current = &request{ID: "R7", Ask: both{"yarın hava nasıl olacak?", "what will the weather be tomorrow?"}.in(s.lang), State: "done",
				Steps: []step{{Name: both{"Hava durumuna baktı", "Checked the weather"}.in(s.lang), Found: both{"İstanbul, 25 Aralık", "Istanbul, 25 December"}.in(s.lang), State: "done"}},
				Answer: both{"Yarın İstanbul’da **parçalı bulutlu**, en yüksek 11°, en düşük 6°.\n\n- Sabah sis olabilir, 10.00’a doğru açılır.\n- Akşam lodos 40 km/sa hıza çıkar.\n- Yağmur beklenmiyor.",
					"Tomorrow in Istanbul: **partly cloudy**, high 11°, low 6°.\n\n- Fog in the morning, clearing by 10.\n- Southerly wind up to 40 km/h in the evening.\n- No rain expected."}.in(s.lang)}
		},
		// steps with long names, and one that names what it is about
		"steps": func(s *stage) {
			s.state, s.word = "working", both{"Çalışıyor", "Working"}
			s.current = &request{ID: "R10", Ask: both{"bluetooth kulaklığım bağlanmıyor", "my bluetooth headphones do not connect"}.in(s.lang), State: "working",
				Steps: []step{
					{Name: both{"Geri dönüş noktası aldı", "Saved a restore point"}.in(s.lang), Found: both{"Ev klasörünün şu anki hâli saklandı.", "Your home folder as it is now."}.in(s.lang), State: "done"},
					{Name: both{"Sistem sürümüne baktı", "Checked the system version"}.in(s.lang), Found: both{"0.1, güncel.", "0.1, up to date."}.in(s.lang), State: "done"},
					{Name: both{"Bluetooth’u yeniden başlatıyor", "Restarting Bluetooth"}.in(s.lang), State: "working"}}}
		},
		// every mark an answer can contain
		"long": func(s *stage) {
			s.current = &request{ID: "R9", Ask: both{"hangi yedekleme yöntemini seçmeliyim, farkları ne?", "which backup should I choose, how do they differ?"}.in(s.lang), State: "done",
				Answer: both{"## Kısa yanıt\nHarici diskin varsa **Kup** yeter. Yoksa _buluta_ yedekle, `rclone` ile kurulabilir.\n\n" +
					"| Yöntem | Yer | Süre |\n|---|---|---|\n| Kup | harici disk | 4 dk |\n| rclone | bulut | 40 dk |\n\n" +
					"1. Diski tak ve adını not et.\n2. Kup’ta klasörleri seç:\n   - Belgeler\n   - Resimler, ama ekran görüntüleri klasörü olmadan, çünkü o klasör her ay kendiliğinden boşalıyor\n3. İlk yedeği hemen al.\n\n" +
					"```sh\nrclone sync ~/Belgeler bulut:Belgeler --dry-run\n```\n> Önce denemeyi çalıştır, hiçbir şey kopyalamaz.\n\nAyrıntılar: [rclone.org](https://rclone.org/docs/)",
					"## In short\nWith an external disk **Kup** is enough. Without one use the _cloud_, `rclone` can do that.\n\n1. Plug in the disk.\n2. Choose the folders:\n   - Documents\n   - Pictures\n3. Make the first backup now."}.in(s.lang)}
		},
		"failed": func(s *stage) {
			s.state, s.word = "failed", both{"Olmadı", "Didn’t work"}
			s.detail = both{"yazıcı ağda görünmüyor", "the printer is not on the network"}
			s.current = &request{ID: "R5", Ask: both{"yazıcıyı ekle", "add the printer"}.in(s.lang), State: "failed",
				Steps: []step{
					{Name: both{"Ağı taradı", "Scanned the network"}.in(s.lang), Found: both{"6 aygıt var, yazıcı yok.", "6 devices, no printer."}.in(s.lang), State: "done"},
					{Name: both{"Yazıcıyı aradı", "Looked for it"}.in(s.lang), Found: both{"Son bilinen adresinde yanıt yok.", "No reply at its last address."}.in(s.lang), State: "failed"}},
				Answer: both{"Yazıcı ağda görünmüyor, hiçbir şey değişmedi. Açık olduğundan ve aynı ağa bağlı olduğundan emin olup yeniden dene.",
					"The printer is not on the network, so nothing changed. Make sure that it is on and on the same network, then try again."}.in(s.lang)}
		},
	}
}

func wifi(lang string, reached int) *request {
	all := []struct{ name, found both }{
		{both{"Kayıtları okudu", "Read the logs"}, both{"Akşamdan beri 7 kez kopmuş, her seferinde kablosuz kart boştaymış.", "It dropped 7 times since the evening, each time while the card was idle."}},
		{both{"Sinyali ölçtü", "Measured the signal"}, both{"Güçlü, −48 dBm. Sorun modemin uzaklığı değil.", "Strong, −48 dBm. The distance to the router is not the problem."}},
		{both{"Kartın ayarına baktı", "Checked the card"}, both{"Güç tasarrufu açık. Kart boştayken uyuyor, uyanırken bağlantı düşüyor.", "Power saving is on. The card sleeps when idle and drops the connection on waking."}},
		{both{"Çevreyi dinliyor", "Listening around"}, both{"Komşu ağlarla aynı kanalda mı, ona bakıyor.", "Checking whether it shares a channel with the neighbours."}},
	}
	r := &request{ID: "R6", Ask: both{"wifi sürekli kopuyor, bak bakalım", "the wifi keeps dropping, have a look"}.in(lang), State: "working"}
	for i, s := range all {
		if i > reached {
			break
		}
		state := "done"
		if i == reached {
			state = "working"
		}
		r.Steps = append(r.Steps, step{Name: s.name.in(lang), Found: s.found.in(lang), State: state})
	}
	return r
}

// story is a day in the life of a computer, and the two before it.
func story(now time.Time) []event {
	midnight := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, now.Location())
	// Early in the day the hours move closer together, so that everything still happened today.
	today := func(ago time.Duration) int64 {
		if gone := now.Sub(midnight); gone < 11*time.Hour {
			ago = time.Duration(float64(ago) * gone.Hours() / 11)
		}
		return now.Add(-ago).UnixMilli()
	}
	older := func(days, hour, minute int) int64 {
		return midnight.AddDate(0, 0, -days).Add(time.Duration(hour)*time.Hour + time.Duration(minute)*time.Minute).UnixMilli()
	}
	events := []event{
		{Time: today(3 * time.Minute), Actor: "memo", Title: both{"Belgeler yedekleniyor", "Backing up documents"}, Detail: both{"Sürüyor, harici diske kopyalıyor.", "Under way, copying to the external disk."}, State: "running", Undo: "no"},
		{Time: today(11 * time.Minute), Actor: "memo", Title: both{"Kablosuz kartın güç tasarrufu kapatıldı", "Wireless power saving turned off"}, Detail: both{"Onayınla yapıldı, o zamandan beri kopmadı.", "Done with your approval, no drops since."}, State: "done", Undo: "yes"},
		{Time: today(168 * time.Minute), Actor: "memo", Title: both{"Taşınma fotoğrafları adlandırıldı", "Photos of the move renamed"}, Detail: both{"18 dosya, çekildikleri güne göre.", "18 files, by the day they were taken."}, State: "done", Undo: "yes"},
		{Time: today(326 * time.Minute), Actor: "memo", Title: both{"Yazıcı eklenemedi", "The printer was not added"}, Detail: both{"Ağda görünmüyor, hiçbir şey değişmedi.", "It is not on the network. Nothing changed."}, State: "failed", Undo: "no"},
		{Time: today(593 * time.Minute), Actor: "user", Title: both{"Eski kurulum dosyaları silindi", "Old installers deleted"}, Detail: both{"İndirilenler’de 2,1 GB yer açıldı.", "2.1 GB freed in Downloads."}, State: "done", Undo: "no"},
		{Time: older(1, 21, 40), Actor: "memo", Title: both{"Güvenlik duvarına 8080 kapısı eklenmek istendi", "Opening port 8080 was asked for"}, Detail: both{}, State: "refused", Undo: "no"},
		{Time: older(1, 9, 20), Actor: "system", Title: both{"Sistem güncellendi", "System updated"}, Detail: both{"Önceki sürüm duruyor.", "The previous version is kept."}, State: "done", Undo: "yes"},
		{Time: older(3, 18, 5), Actor: "memo", Title: both{"Bluetooth yeniden başlatıldı", "Bluetooth restarted"}, Detail: both{"Kulaklık yeniden bağlandı.", "The headphones are connected again."}, State: "undone", Undo: "done"},
		{Time: older(3, 11, 12), Actor: "memo", Title: both{"GIMP kuruldu", "GIMP installed"}, Detail: both{"Uygulama mağazasından, 118 MB.", "From the app store, 118 MB."}, State: "done", Undo: "yes"},
	}
	for i := range events {
		events[i].ID = fmt.Sprintf("E%d", i+1)
		events[i].UID = 1000
	}
	return events
}
