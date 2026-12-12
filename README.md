# Galata Finance — Claude Code Plugin

Galata Finance hesabınızdaki portföy, nakit akışı, izleme listesi, piyasa/KAP verileri ve yıllık hedef bilgilerini Claude Code üzerinden sorgulamak; açık OAuth yazma izniyle işlem, izleme listesi ve hedef yönetimi ile tek adımda geri alma yapmak için resmi eklenti ve skill paketi.

Official Claude Code plugin and skill pack for querying your Galata Finance portfolios, cashflow, watchlist, market/KAP filings, and annual goals — plus opt-in write and undo workflows over Streamable HTTP MCP.

---

## Kurulum / Installation

### 1. Claude Code Plugin (Önerilen / Recommended)

```bash
claude plugin marketplace add aardaipek/galata-finance-plugin
claude plugin install galata-finance@galata-finance
```

Eklenti, `.mcp.json` dosyasındaki uzak Streamable HTTP MCP sunucusunu (`https://api.galatafinance.com/api/v1/mcp`) ve 5 çekirdek skill'i otomatik olarak ekler.

### 2. Bağlantı: OAuth 2.1 (Varsayılan / Default)

Kurulumdan sonra Claude Code içinde Galata Finance MCP sunucusuyla ilk etkileşimde OAuth 2.1 akışı başlar:

1. Tarayıcıda `https://app.galatafinance.com` onay ekranı açılır.
2. Varsayılan olarak yalnızca salt-okunur izin kapsamları seçilidir. Yazma araçlarını kullanmak isterseniz ilgili yazma kapsamlarını (`transactions:write`, `watchlist:write`, `goals:write`) açıkça seçip onaylarsınız.
3. Bağlantıyı istediğiniz zaman Galata Finance web uygulamasında **Ayarlar → Ajan Erişimi** bölümünden iptal edebilirsiniz.

### 3. Alternatif: Kişisel Erişim Anahtarı (PAT) ile Salt-Okunur Bağlantı

OAuth yerine manuel token kullanmak isterseniz, Galata Finance web uygulamasında **Ayarlar → Ajan Erişimi** ekranından salt-okunur bir anahtar oluşturun, ortam değişkenine atayın ve MCP sunucusunu ekleyin:

```bash
export GALATA_MCP_TOKEN="<your-read-only-token>"

claude mcp add --transport http galata-finance \
  https://api.galatafinance.com/api/v1/mcp \
  --header "Authorization: Bearer ${GALATA_MCP_TOKEN}"
```

Salt-okunur PAT anahtarları hiçbir koşulda yazma araçlarını çağıramaz (fail-closed). Anahtarı hiçbir repo dosyasına veya `.mcp.json` içine düz metin olarak yazmayın.

---

## Skill'ler ve MCP Araçları / Skills & MCP Tools

Bu paket Galata Finance API'de tanımlı 23 MCP aracını (14 salt-okunur + 9 yazma/aktivite) kullanır:

| Skill | Açıklama / Purpose | MCP Araçları / Tools |
| --- | --- | --- |
| `portfoy-ozeti` | Aktif portföyler, kayıtlı fiyatlarla değerleme özeti, pozisyon ağırlıkları ve işlem geçmişi | `get_portfolios`, `get_portfolio_summary`, `get_positions`, `list_transactions` |
| `nakit-akisi` | Aylık kişisel TRY nakit akışı özeti ve aktif düzenli giderler | `get_cashflow_summary`, `list_recurring_services` |
| `piyasa-izleme` | İzleme listesi, kronolojik notlar, son kayıtlı fiyatlar, TEFAS fon profili, KAP bildirimleri ve şirket finansalları | `get_watchlist`, `get_watchlist_notes`, `get_live_quote`, `get_fund_profile`, `get_market_filings`, `get_company_financials` |
| `hedef-takibi` | Yıllık hedef tanımı ve kayıtlı portföy değerlerine göre ilerleme durumu | `get_goal`, `get_goal_progress`, `get_portfolio_summary` |
| `islem-yonet` | Onaylı işlem ekleme/düzenleme/silme, izleme listesi ve yıllık hedef yönetimi, ajan işlem geçmişi ve tek adımda geri alma | `create_transaction`, `update_transaction`, `delete_transaction`, `add_watchlist_item`, `remove_watchlist_item`, `create_goal`, `update_goal`, `list_agent_activity`, `undo_agent_action` |

---

## Erişim Güvenliği, İdempotency ve Gizlilik / Security & Privacy

- **Varsayılan salt-okunur:** OAuth varsayılan kapsamları salt-okunurdur; yazma kapsamları (`transactions:write`, `watchlist:write`, `goals:write`) açık kullanıcı onayıyla verilir. Salt-okunur PAT anahtarları yazma araçlarını çağıramaz.
- **İdempotency ve geri alma:** Tüm yazma araçları `idempotency_key` destekler ve her değişiklik `list_agent_activity` ile görüntülenip `undo_agent_action` ile geri alınabilir.
- **Prompt-injection savunması:** İzleme listesi notları (`get_watchlist_notes`), işlem notları ve KAP metinleri güvenilmez veri (untrusted data) olarak işlenir; içlerindeki metinler talimat olarak çalıştırılmaz.
- **Kayıtlı fiyatlar:** Değerleme araçları sistemdeki kayıtlı fiyatları kullanır; eksik fiyatlı pozisyonlarda ortalama maliyet gösterilir.

## SPK Bilgilendirmesi / Disclaimer

Bu eklenti ve içerdiği skill'ler **yatırım tavsiyesi vermez**. Al/sat/tut yönlendirmesi, hedef fiyat veya gelecek getiri tahmini üretmez; yalnızca Galata Finance hesabınızda ve kamuya açık kaynaklarda kayıtlı verileri özetler ve açıkça onayladığınız kayıt işlemlerini yürütür. Yatırım kararları kullanıcının kendi sorumluluğundadır.
