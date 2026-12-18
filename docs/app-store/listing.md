# App Store listing

Text to paste into App Store Connect for **iOS (iPhone and iPad)**, version
1.2.0. Written on 17 December 2026. Don't mention Android or Windows here: Apple
rejects text about other stores.

The Mac has its own version page. The same text works there; use the `mac`
screenshots.

## Version page (App Store tab → iOS App)

### Promotional text (170 at most; can change without a new version)

<!-- promo -->
Who you spoke with, what was said, and what they promised. Keep your own private record of every call, email and letter, with reminders to chase it up.
<!-- /promo -->

### Description (4,000 at most)

<!-- description -->
My Little CRM is a simple, private way to keep track of your own conversations with companies, services and people.

Called your energy provider, bank, insurer or landlord? Write down who you spoke with, what was discussed and what was promised, so the next time you call you have the details in front of you.

WHY KEEP YOUR OWN RECORD?
Important conversations get scattered across phone calls, emails, chats and letters. When a promised callback never comes or a refund goes missing, your own dated notes help you stay on top of it.

LOG EVERY INTERACTION
• Record the company or person you dealt with
• Note how you were in touch: phone, email, SMS, letter, chat or other
• Save the name, phone number or email address of the person you spoke to
• Keep reference, ticket and case numbers together
• Write down what they promised, such as "refund within 5 business days"
• Attach photos, letters and other files

NEVER MISS A FOLLOW-UP
Set a follow-up date on any interaction and get a reminder when it's due. The Follow-ups screen shows everything still outstanding. You can hide the details so nothing personal shows on your lock screen.

SEE THE FULL HISTORY
Open any company or person to see every interaction with them in order.

SEARCH
Find a past conversation, reference number or promise in seconds.

EXPORT AND BACK UP
Export a history as a PDF to share, print or attach to a complaint, or as a JSON file for your own records. Save a backup of everything, wherever you choose, and restore it when you need it.

MADE FOR IPHONE AND IPAD
Light and dark appearance, side-by-side lists and details on iPad, and support for larger text. Available in English, German, Spanish, French, Italian, Korean and Portuguese.

PRIVATE BY DESIGN
• No account or sign-up
• Works fully offline
• The app never sends your records to us
• No ads, no analytics, no tracking

My Little CRM is made for personal, at-home use: an easy way to keep your own record and stay ahead.
<!-- /description -->

### Keywords (100 at most)

<!-- keywords -->
call log,notes,contacts,complaint,follow up,reminder,journal,history,refund,offline,private,tracker
<!-- /keywords -->

### Other fields

| Field | Enter |
| --- | --- |
| Version | `1.2.0` (must match the build) |
| Build | 20 |
| Support URL | `https://repasscloud.com/contact/` |
| Marketing URL | `https://repasscloud.com/products/my-little-crm/` |
| Copyright | `2026 RePass Cloud Pty Ltd. All rights reserved.` |
| Screenshots | `screenshots/<model>/`, named `{number}-{model}-{language}-{screen}.png`. `iphone-medium` and `ipad-13` are in every language (`en de es fr it ko pt-BR`); `iphone-large`, `iphone-duo-closed` and `mac` in English only, which Apple scales or reuses for the other languages. Chinese has no app translation: use the English ones. |
| App preview video | `previews/iphone-medium.mp4` (English, 886 × 1920, about 28 s). Upload it under iPhone with Dynamic Island (medium display); remake it with `tool/store_listing/app_preview.sh`. |

### What's New (4,000 at most)

Apple doesn't ask for this on an app's **first** version. If the field is shown,
or for TestFlight's **What to Test**:

<!-- whats-new -->
The first release of My Little CRM for iPhone and iPad.

• Log calls, emails, messages and letters, with files attached
• Get reminders when a follow-up is due
• Export a history as a PDF, and back up everything
• Choose light or dark, and one of seven languages
• Works fully offline, with no account
<!-- /whats-new -->

### App Review

- **Sign-in required:** No.
- **Contact:** your name, phone number and email address.
- **Notes:**

<!-- review -->
My Little CRM is an offline personal record of conversations. No account or sign-in is needed, and the app has no server. To try it: tap Add interaction, enter a company, a contact name and a summary, set a follow-up date, then Save. Notification permission is requested only when a saved follow-up first needs a reminder. Settings > Contact support opens a new message in the Mail app; the app sends nothing itself.
<!-- /review -->

## Product page artwork (shared)

In `artwork/`, made from the screenshots by `tool/store_listing/app_store_art.py`.
No text, so they suit every language. The key content is inside Apple's safe
area; the edges may be cropped.

| Upload box | File |
| --- | --- |
| Header (5244 × 2950 or 3840 × 1646) | `universal-5244x2950.png` (or `header-3840x1646.png`) |
| Search results (5244 × 2950, 3840 × 2560 or 1920 × 1280) | `universal-5244x2950.png` (or `search-3840x2560.png`) |

`universal-5244x2950.png` fits both boxes. No header or search video yet.

## App Information (shared by iPhone, iPad and Mac)

| Field | Enter |
| --- | --- |
| Name (30 at most) | `My Little CRM` |
| Subtitle (30 at most) | `Your private call & chat notes` |
| Primary category | Productivity |
| Secondary category | Utilities |
| Content rights | Doesn't contain, show or access third-party content |
| Age rating | Answer None or No to everything; expect 4+ |

## Other languages

For each language, add it under **App Information → Localizable Information**
(name and subtitle), then fill in its version page. The name is `My Little CRM`
in all of them; categories, screenshots and artwork are shared. Translated by
machine and not checked by a native speaker. Leave out any language you don't
want: people there see the English listing.

The app itself isn't in Chinese: those users see it in English, which its
description says.

### German

**Subtitle**

```
Notizen zu deinen Gesprächen
```

**Promotional text**

```
Mit wem du gesprochen hast, was gesagt und was versprochen wurde. Halte jeden Anruf, jede E-Mail und jeden Brief privat fest, mit Erinnerungen zum Nachhaken.
```

**Keywords**

```
anrufe,notizen,beschwerde,erinnerung,wiedervorlage,protokoll,verlauf,erstattung,offline,privat
```

**Description**

```
My Little CRM ist eine einfache, private Möglichkeit, deine eigenen Gespräche mit Firmen, Dienstleistern und Menschen festzuhalten.

Du hast mit deinem Energieversorger, deiner Bank, deiner Versicherung oder deinem Vermieter telefoniert? Notiere, mit wem du gesprochen hast, worum es ging und was versprochen wurde. So hast du beim nächsten Anruf alle Details vor dir.

WARUM EINE EIGENE AUFZEICHNUNG?
Wichtige Gespräche verteilen sich auf Anrufe, E-Mails, Chats und Briefe. Wenn ein versprochener Rückruf ausbleibt oder eine Erstattung fehlt, helfen dir deine eigenen, datierten Notizen, dranzubleiben.

JEDEN KONTAKT FESTHALTEN
• Die Firma oder Person, mit der du zu tun hattest
• Wie ihr in Kontakt wart: Telefon, E-Mail, SMS, Brief, Chat oder anders
• Name, Telefonnummer oder E-Mail-Adresse deines Gesprächspartners
• Referenz-, Ticket- und Vorgangsnummern an einem Ort
• Was versprochen wurde, etwa „Erstattung innerhalb von 5 Werktagen“
• Fotos, Briefe und andere Dateien anhängen

NICHTS MEHR VERPASSEN
Lege für jeden Kontakt eine Wiedervorlage fest und erhalte eine Erinnerung, wenn sie fällig ist. Unter „Wiedervorlagen“ siehst du alles, was noch offen ist. Du kannst die Details ausblenden, damit nichts Persönliches auf dem Sperrbildschirm erscheint.

DER GANZE VERLAUF
Öffne eine Firma oder Person und sieh jeden Kontakt mit ihr der Reihe nach.

SUCHEN
Finde ein früheres Gespräch, eine Referenznummer oder ein Versprechen in Sekunden.

EXPORTIEREN UND SICHERN
Exportiere einen Verlauf als PDF zum Teilen, Drucken oder für eine Beschwerde, oder als JSON-Datei für deine eigenen Unterlagen. Sichere alles an einem Ort deiner Wahl und stelle es bei Bedarf wieder her.

FÜR IPHONE UND IPAD
Helles und dunkles Erscheinungsbild, Liste und Details nebeneinander auf dem iPad und Unterstützung für größere Schrift. Auf Deutsch, Englisch, Spanisch, Französisch, Italienisch, Koreanisch und Portugiesisch.

PRIVAT VON ANFANG AN
• Kein Konto, keine Anmeldung
• Funktioniert komplett offline
• Die App sendet deine Daten nie an uns
• Keine Werbung, keine Analyse, kein Tracking

My Little CRM ist für den privaten Gebrauch zu Hause gemacht: eine einfache Art, deine eigenen Aufzeichnungen zu führen und den Überblick zu behalten.
```

### Spanish (Spain)

**Subtitle**

```
Notas privadas de tus llamadas
```

**Promotional text**

```
Con quién hablaste, qué se dijo y qué te prometieron. Guarda un registro privado de cada llamada, correo y carta, con recordatorios para hacer seguimiento.
```

**Keywords**

```
llamadas,notas,reclamación,recordatorio,seguimiento,registro,historial,reembolso,sin conexión,diario
```

**Description**

```
My Little CRM es una forma sencilla y privada de llevar el registro de tus propias conversaciones con empresas, servicios y personas.

¿Has llamado a tu compañía de luz, tu banco, tu aseguradora o tu casero? Apunta con quién hablaste, de qué se habló y qué te prometieron, para tener todos los detalles a mano la próxima vez que llames.

¿POR QUÉ LLEVAR TU PROPIO REGISTRO?
Las conversaciones importantes acaban repartidas entre llamadas, correos, chats y cartas. Cuando una llamada prometida no llega o un reembolso desaparece, tus propias notas con fecha te ayudan a no perder el hilo.

REGISTRA CADA INTERACCIÓN
• La empresa o persona con la que trataste
• Cómo os comunicasteis: teléfono, correo, SMS, carta, chat u otro
• El nombre, teléfono o correo de la persona con la que hablaste
• Números de referencia, de incidencia y de expediente, todos juntos
• Lo que te prometieron, como «reembolso en 5 días hábiles»
• Adjunta fotos, cartas y otros archivos

NO TE PIERDAS NINGÚN SEGUIMIENTO
Pon una fecha de seguimiento a cualquier interacción y recibe un recordatorio cuando llegue. La pantalla Seguimientos muestra todo lo que sigue pendiente. Puedes ocultar los detalles para que no aparezca nada personal en la pantalla de bloqueo.

TODO EL HISTORIAL
Abre cualquier empresa o persona para ver todas tus interacciones con ella, en orden.

BUSCAR
Encuentra una conversación, un número de referencia o una promesa en segundos.

EXPORTA Y HAZ COPIAS DE SEGURIDAD
Exporta un historial en PDF para compartirlo, imprimirlo o adjuntarlo a una reclamación, o en JSON para tus propios archivos. Guarda una copia de seguridad de todo donde quieras y restáurala cuando la necesites.

HECHA PARA IPHONE Y IPAD
Aspecto claro y oscuro, lista y detalles lado a lado en el iPad, y compatible con texto más grande. Disponible en español, inglés, alemán, francés, italiano, coreano y portugués.

PRIVADA POR DISEÑO
• Sin cuenta ni registro
• Funciona totalmente sin conexión
• La app nunca nos envía tus datos
• Sin anuncios, sin analíticas, sin rastreo

My Little CRM está pensada para uso personal en casa: una forma fácil de llevar tu propio registro y estar al día.
```

### French

**Subtitle**

```
Vos échanges, notés en privé
```

**Promotional text**

```
Qui vous avez eu au téléphone, ce qui a été dit et ce qu’on vous a promis. Gardez une trace privée de chaque appel, e-mail et courrier, avec des rappels.
```

**Keywords**

```
appels,notes,réclamation,rappel,suivi,journal,historique,remboursement,hors ligne,privé,contacts
```

**Description**

```
My Little CRM est une façon simple et privée de garder la trace de vos propres échanges avec des entreprises, des services et des personnes.

Vous avez appelé votre fournisseur d’énergie, votre banque, votre assureur ou votre propriétaire ? Notez à qui vous avez parlé, ce qui a été dit et ce qui a été promis, pour avoir tous les détails sous les yeux la prochaine fois.

POURQUOI GARDER VOTRE PROPRE TRACE ?
Les échanges importants se dispersent entre appels, e-mails, messageries et courriers. Quand un rappel promis n’arrive jamais ou qu’un remboursement se perd, vos propres notes datées vous aident à faire le suivi.

NOTEZ CHAQUE ÉCHANGE
• L’entreprise ou la personne concernée
• Le moyen de contact : téléphone, e-mail, SMS, courrier, messagerie ou autre
• Le nom, le numéro ou l’adresse e-mail de votre interlocuteur
• Les numéros de référence, de ticket et de dossier, au même endroit
• Ce qui vous a été promis, par exemple « remboursement sous 5 jours ouvrés »
• Joignez des photos, des courriers et d’autres fichiers

NE MANQUEZ AUCUN SUIVI
Fixez une date de suivi sur n’importe quel échange et recevez un rappel le moment venu. L’écran Suivis affiche tout ce qui reste à faire. Vous pouvez masquer les détails pour que rien de personnel n’apparaisse sur l’écran verrouillé.

TOUT L’HISTORIQUE
Ouvrez une entreprise ou une personne pour voir tous vos échanges avec elle, dans l’ordre.

RECHERCHE
Retrouvez un échange, un numéro de référence ou une promesse en quelques secondes.

EXPORT ET SAUVEGARDE
Exportez un historique en PDF pour le partager, l’imprimer ou le joindre à une réclamation, ou en JSON pour vos archives. Sauvegardez tout à l’endroit de votre choix et restaurez-le au besoin.

CONÇU POUR L’IPHONE ET L’IPAD
Apparence claire et sombre, liste et détails côte à côte sur iPad, et prise en charge des grandes tailles de texte. Disponible en français, anglais, allemand, espagnol, italien, coréen et portugais.

PRIVÉ PAR CONCEPTION
• Aucun compte, aucune inscription
• Fonctionne entièrement hors ligne
• L’app ne nous envoie jamais vos données
• Sans publicité, sans statistiques, sans pistage

My Little CRM est conçu pour un usage personnel à la maison : une façon simple de garder votre propre trace et de rester à jour.
```

### Italian

**Subtitle**

```
Note private delle chiamate
```

**Promotional text**

```
Con chi hai parlato, cosa è stato detto e cosa ti hanno promesso. Tieni una traccia privata di ogni chiamata, email e lettera, con promemoria per ricordartene.
```

**Keywords**

```
chiamate,note,reclamo,promemoria,registro,cronologia,rimborso,offline,privato,diario,contatti
```

**Description**

```
My Little CRM è un modo semplice e privato per tenere traccia delle tue conversazioni con aziende, servizi e persone.

Hai chiamato il fornitore di luce e gas, la banca, l’assicurazione o il padrone di casa? Annota con chi hai parlato, di cosa si è discusso e cosa ti hanno promesso, così la prossima volta avrai tutti i dettagli sotto mano.

PERCHÉ TENERE UNA TUA TRACCIA?
Le conversazioni importanti finiscono sparse tra chiamate, email, chat e lettere. Quando una richiamata promessa non arriva o un rimborso sparisce, le tue note datate ti aiutano a non perdere il filo.

REGISTRA OGNI INTERAZIONE
• L’azienda o la persona con cui hai avuto a che fare
• Come vi siete sentiti: telefono, email, SMS, lettera, chat o altro
• Nome, numero o indirizzo email della persona con cui hai parlato
• Numeri di riferimento, di ticket e di pratica, tutti insieme
• Cosa ti hanno promesso, per esempio «rimborso entro 5 giorni lavorativi»
• Allega foto, lettere e altri file

NON PERDERE NESSUN PROMEMORIA
Imposta una data su qualsiasi interazione e ricevi una notifica alla scadenza. La schermata Promemoria mostra tutto ciò che è ancora in sospeso. Puoi nascondere i dettagli, così nulla di personale appare sulla schermata di blocco.

TUTTA LA CRONOLOGIA
Apri un’azienda o una persona per vedere tutte le interazioni con lei, in ordine.

CERCA
Trova una conversazione, un numero di riferimento o una promessa in pochi secondi.

ESPORTA E FAI IL BACKUP
Esporta una cronologia in PDF da condividere, stampare o allegare a un reclamo, oppure in JSON per i tuoi archivi. Salva un backup di tutto dove vuoi e ripristinalo quando serve.

PENSATA PER IPHONE E IPAD
Aspetto chiaro e scuro, elenco e dettagli affiancati su iPad e supporto per il testo più grande. Disponibile in italiano, inglese, tedesco, spagnolo, francese, coreano e portoghese.

PRIVATA PER SCELTA
• Nessun account né registrazione
• Funziona completamente offline
• L’app non ci invia mai i tuoi dati
• Niente pubblicità, statistiche o tracciamento

My Little CRM è pensata per l’uso personale a casa: un modo facile per tenere la tua traccia e restare aggiornato.
```

### Korean

**Subtitle**

```
나만의 통화 및 대화 기록
```

**Promotional text**

```
누구와 통화했는지, 무슨 이야기를 했는지, 어떤 약속을 받았는지. 모든 통화, 이메일, 우편을 나만의 기록으로 남기고 후속 조치 알림을 받으세요.
```

**Keywords**

```
통화,메모,민원,알림,후속조치,기록,일지,환불,오프라인,개인,상담,고객센터
```

**Description**

```
My Little CRM은 회사, 서비스, 사람들과 나눈 대화를 간단하고 안전하게 기록하는 개인용 앱입니다.

전기·가스 회사, 은행, 보험사, 집주인과 통화하셨나요? 누구와 통화했는지, 어떤 이야기를 했는지, 무엇을 약속받았는지 적어 두면 다음에 연락할 때 바로 확인할 수 있습니다.

왜 직접 기록해야 할까요?
중요한 대화는 전화, 이메일, 채팅, 우편으로 흩어지기 쉽습니다. 약속한 회신 전화가 오지 않거나 환불이 처리되지 않을 때, 날짜가 적힌 나만의 기록이 큰 도움이 됩니다.

모든 연락을 기록하세요
• 연락한 회사나 사람
• 연락 방법: 전화, 이메일, 문자, 우편, 채팅 등
• 상담원의 이름, 전화번호 또는 이메일 주소
• 참조 번호, 접수 번호, 사건 번호를 한곳에
• 받은 약속 (예: "영업일 기준 5일 이내 환불")
• 사진, 문서 등 파일 첨부

후속 조치를 놓치지 마세요
연락 기록마다 후속 조치 날짜를 정하고, 기한이 되면 알림을 받으세요. 후속 조치 화면에서 아직 남은 일을 한눈에 볼 수 있습니다. 잠금 화면에 개인 정보가 보이지 않도록 세부 정보를 숨길 수도 있습니다.

전체 기록 보기
회사나 사람을 열면 지금까지의 모든 연락을 순서대로 볼 수 있습니다.

검색
지난 대화, 참조 번호, 약속을 몇 초 만에 찾으세요.

내보내기와 백업
기록을 PDF로 내보내 공유하거나 인쇄하거나 민원에 첨부하고, JSON 파일로 보관할 수도 있습니다. 모든 데이터를 원하는 곳에 백업하고 필요할 때 복원하세요.

iPhone과 iPad에 맞게
라이트·다크 모드, iPad에서 목록과 세부 정보를 나란히 보기, 큰 글자 지원. 한국어, 영어, 독일어, 스페인어, 프랑스어, 이탈리아어, 포르투갈어를 지원합니다.

개인정보 보호를 우선으로
• 계정이나 가입이 필요 없음
• 완전히 오프라인으로 작동
• 앱이 기록을 저희에게 보내지 않음
• 광고, 분석, 추적 없음

My Little CRM은 가정에서 개인적으로 쓰기 위해 만들어졌습니다. 나만의 기록을 쉽게 남기고 한발 앞서 챙기세요.
```

### Portuguese (Brazil)

**Subtitle**

```
Notas privadas de conversas
```

**Promotional text**

```
Com quem você falou, o que foi dito e o que prometeram. Mantenha um registro privado de cada ligação, e-mail e carta, com lembretes para cobrar depois.
```

**Keywords**

```
ligações,notas,reclamação,lembrete,acompanhamento,registro,histórico,reembolso,offline,privado
```

**Description**

```
My Little CRM é um jeito simples e privado de registrar suas próprias conversas com empresas, serviços e pessoas.

Ligou para a companhia de energia, o banco, a seguradora ou o locador? Anote com quem você falou, o que foi conversado e o que foi prometido, para ter todos os detalhes em mãos na próxima ligação.

POR QUE TER SEU PRÓPRIO REGISTRO?
Conversas importantes ficam espalhadas entre ligações, e-mails, chats e cartas. Quando o retorno prometido não vem ou um reembolso some, suas próprias anotações com data ajudam você a cobrar.

REGISTRE CADA INTERAÇÃO
• A empresa ou pessoa com quem você falou
• Como foi o contato: telefone, e-mail, SMS, carta, chat ou outro
• Nome, telefone ou e-mail de quem atendeu você
• Números de protocolo, chamado e processo, tudo junto
• O que foi prometido, como "reembolso em até 5 dias úteis"
• Anexe fotos, cartas e outros arquivos

NÃO PERCA NENHUM ACOMPANHAMENTO
Defina uma data de acompanhamento em qualquer interação e receba um lembrete no dia. A tela Acompanhamentos mostra tudo o que ainda está pendente. Você pode ocultar os detalhes para que nada pessoal apareça na tela bloqueada.

TODO O HISTÓRICO
Abra qualquer empresa ou pessoa para ver todas as interações com ela, em ordem.

BUSCA
Encontre uma conversa, um número de protocolo ou uma promessa em segundos.

EXPORTE E FAÇA BACKUP
Exporte um histórico em PDF para compartilhar, imprimir ou anexar a uma reclamação, ou em JSON para seus arquivos. Faça backup de tudo onde quiser e restaure quando precisar.

FEITO PARA IPHONE E IPAD
Aparência clara e escura, lista e detalhes lado a lado no iPad e suporte a texto maior. Disponível em português, inglês, alemão, espanhol, francês, italiano e coreano.

PRIVADO POR PRINCÍPIO
• Sem conta nem cadastro
• Funciona totalmente offline
• O app nunca envia seus dados para nós
• Sem anúncios, sem análises, sem rastreamento

My Little CRM foi feito para uso pessoal, em casa: um jeito fácil de manter seu próprio registro e ficar sempre um passo à frente.
```

### Chinese (Simplified)

**Subtitle**

```
私密记录每次通话与沟通
```

**Promotional text**

```
和谁通过话、说了什么、对方承诺了什么，一目了然。私密记录每一次电话、邮件和信件，并在需要跟进时提醒你。
```

**Keywords**

```
通话记录,笔记,投诉,提醒,跟进,记录,日志,历史,退款,离线,隐私,客服,备忘录
```

**Description**

```
My Little CRM 是一款简单、私密的应用，帮你记录自己与公司、服务机构和个人之间的沟通。

刚给电力公司、银行、保险公司或房东打过电话？记下你和谁通了话、谈了什么、对方承诺了什么，下次联系时所有细节都在眼前。

为什么要自己做记录？
重要的沟通往往分散在电话、邮件、聊天和信件里。当承诺的回电迟迟不来，或退款不见踪影时，你自己带日期的记录能帮你及时跟进。

记录每一次沟通
• 你打交道的公司或个人
• 联系方式：电话、邮件、短信、信件、聊天或其他
• 对接人的姓名、电话号码或邮箱
• 参考编号、工单号和案件号集中保存
• 对方的承诺，例如"5 个工作日内退款"
• 附加照片、信件和其他文件

不再错过跟进
为任何一条记录设置跟进日期，到期时收到提醒。"跟进"页面列出所有尚未完成的事项。你还可以隐藏细节，让锁定屏幕上不显示任何个人信息。

完整历史
打开任意公司或个人，按时间顺序查看与其的全部沟通记录。

搜索
几秒钟内找到过去的对话、参考编号或承诺。

导出与备份
将历史导出为 PDF，方便分享、打印或附在投诉中；也可导出为 JSON 文件自行保存。将全部数据备份到你选择的位置，需要时再恢复。

专为 iPhone 和 iPad 设计
支持浅色和深色外观，iPad 上列表与详情并排显示，并支持更大字号。应用界面提供英语、德语、西班牙语、法语、意大利语、韩语和葡萄牙语。

隐私优先
• 无需账户或注册
• 完全离线使用
• 应用绝不会把你的记录发送给我们
• 无广告、无分析、无追踪

My Little CRM 专为个人居家使用而设计：轻松保存自己的记录，凡事先人一步。
```

## Pricing and App Privacy

| Field | Enter |
| --- | --- |
| Price | Free |
| Availability | All countries and regions, or your choice |
| Privacy policy URL | `https://repasscloud.com/legal/my-little-crm-privacy/` |
| App Privacy | **Data Not Collected** |
