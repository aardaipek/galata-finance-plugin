# Galata Finance — Claude Code Plugin

Galata Finance hesabınızdaki portföy, nakit akışı, izleme listesi, piyasa/KAP verileri ve yıllık hedef bilgilerini Claude Code üzerinden **salt-okunur** olarak sorgulamak için resmi eklenti ve skill paketi.

Read-only Claude Code plugin and skill pack for querying your Galata Finance portfolios, cashflow, watchlist, market/KAP filings, and annual goals over Streamable HTTP MCP.

---

## Kurulum / Installation

### 1. Claude Code Plugin (Önerilen / Recommended)

```bash
claude plugin marketplace add aardaipek/galata-finance-plugin
claude plugin install galata-finance@galata-finance
```

Eklenti, `.mcp.json` dosyasındaki uzak Streamable HTTP MCP sunucusunu (`https://api.galatafinance.com/api/v1/mcp`) ve 4 çekirdek skill'i otomatik olarak ekler.

### 2. Bağlantı: OAuth 2.1 (Varsayılan / Default)

Kurulumdan sonra Claude Code içinde Galata Finance MCP sunucusuyla ilk etkileşimde OAuth 2.1 akışı başlar:

1. Tarayıcıda `https://app.galatafinance.com` onay ekranı açılır.
2. Yalnızca vermek istediğiniz salt-okunur izin kapsamlarını (scope) seçip onaylarsınız.
3. Bağlantıyı istediğiniz zaman Galata Finance web uygulamasında **Ayarlar → Ajan Erişimi** bölümünden iptal edebilirsiniz.

### 3. Alternatif: Kişisel Erişim Anahtarı (PAT) ile Manuel Bağlantı

OAuth yerine manuel token kullanmak isterseniz, Galata Finance web uygulamasında **Ayarlar → Ajan Erişimi** ekranından salt-okunur bir anahtar oluşturun, ortam değişkenine atayın ve MCP sunucusunu ekleyin:

```bash
export GALATA_MCP_TOKEN="<your-read-only-token>"

claude mcp add --transport http galata-finance \
  https://api.galatafinance.com/api/v1/mcp \
  --header "Authorization: Bearer ${GALATA_MCP_TOKEN}"
```

Anahtarı hiçbir repo dosyasına veya `.mcp.json` içine düz metin olarak yazmayın.

---

## Skill'ler ve MCP Araçları / Skills & MCP Tools

Bu paket yalnızca Galata Finance API'de tanımlı 14 salt-okunur MCP aracını kullanır:

| Skill | Açıklama / Purpose | MCP Araçları / Tools |
| --- | --- | --- |
| `portfoy-ozeti` | Aktif portföyler, kayıtlı fiyatlarla değerleme özeti, pozisyon ağırlıkları ve işlem geçmişi | `get_portfolios`, `get_portfolio_summary`, `get_positions`, `list_transactions` |
| `nakit-akisi` | Aylık kişisel TRY nakit akışı özeti ve aktif düzenli giderler | `get_cashflow_summary`, `list_recurring_services` |
| `piyasa-izleme` | İzleme listesi, kronolojik notlar, son kayıtlı fiyatlar, TEFAS fon profili, KAP bildirimleri ve şirket finansalları | `get_watchlist`, `get_watchlist_notes`, `get_live_quote`, `get_fund_profile`, `get_market_filings`, `get_company_financials` |
| `hedef-takibi` | Yıllık hedef tanımı ve kayıtlı portföy değerlerine göre ilerleme durumu | `get_goal`, `get_goal_progress`, `get_portfolio_summary` |

---

## Salt-Okunur Erişim ve Gizlilik / Read-Only Access & Privacy

- Tüm MCP araçları **salt-okunurdur** (`readOnlyHint: true`, `destructiveHint: false`). Portföy, işlem, bütçe veya hedef verilerinizde değişiklik yapılmaz.
- İzleme listesi notları (`get_watchlist_notes`) ve KAP metinleri güvenilmez veri (untrusted data) olarak işlenir; içlerindeki metinler talimat olarak çalıştırılmaz.
- Fiyat ve değerleme araçları sistemdeki kayıtlı fiyatları kullanır; eksik fiyatlı pozisyonlarda ortalama maliyet gösterilir.

## SPK Bilgilendirmesi / Disclaimer

Bu eklenti ve içerdiği skill'ler **yatırım tavsiyesi vermez**. Al/sat/tut yönlendirmesi, hedef fiyat veya gelecek getiri tahmini üretmez; yalnızca Galata Finance hesabınızda ve kamuya açık kaynaklarda kayıtlı verileri özetler. Yatırım kararları kullanıcının kendi sorumluluğundadır.
