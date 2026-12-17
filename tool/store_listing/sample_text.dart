// The sample records in each of the app's languages, for the store
// screenshots. Fictional, like the English. Brand names stay as they are.

/// What the screenshot walkthrough types, in one language.
typedef SampleDemo = ({
  String party,
  String summary,
  String contact,
  String search,
});

const sampleDemo = <String, SampleDemo>{
  'en': (
    party: 'Harbour Bank',
    summary: 'Called to chase the duplicate charge refund',
    contact: 'Marcus',
    search: 'refund',
  ),
  'de': (
    party: 'Harbour Bank',
    summary: 'Wegen der Erstattung der doppelten Buchung nachgefragt',
    contact: 'Marcus',
    search: 'Erstattung',
  ),
  'es': (
    party: 'Harbour Bank',
    summary: 'Llamé para reclamar el reembolso del cargo duplicado',
    contact: 'Marcus',
    search: 'reembolso',
  ),
  'fr': (
    party: 'Harbour Bank',
    summary: 'Appel pour relancer le remboursement du double débit',
    contact: 'Marcus',
    search: 'remboursement',
  ),
  'it': (
    party: 'Harbour Bank',
    summary: 'Chiamato per sollecitare il rimborso dell’addebito doppio',
    contact: 'Marcus',
    search: 'rimborso',
  ),
  'ko': (
    party: 'Harbour Bank',
    summary: '중복 결제 환불 건으로 전화함',
    contact: '민준',
    search: '환불',
  ),
  'pt': (
    party: 'Harbour Bank',
    summary: 'Liguei para cobrar o reembolso da cobrança duplicada',
    contact: 'Marcus',
    search: 'reembolso',
  ),
};

/// English text to its translation; anything missing stays English.
const sampleText = <String, Map<String, String>>{
  'de': {
    'BrightSure Insurance': 'BrightSure Versicherung',
    'Northside Property Management': 'Hausverwaltung Nordstadt',
    'City Council': 'Stadtverwaltung',
    'Disputed estimated meter reading': 'Geschätzten Zählerstand angefochten',
    'Bill to be re-issued from an actual reading':
        'Rechnung wird nach echtem Zählerstand neu erstellt',
    'Refund for duplicate card charge': 'Erstattung für doppelte Kartenbuchung',
    'Refund within 5 business days': 'Erstattung innerhalb von 5 Werktagen',
    'Revised home insurance quote promised':
        'Neues Angebot für Hausratversicherung zugesagt',
    'New quote emailed by Friday': 'Neues Angebot bis Freitag per E-Mail',
    'Leaking kitchen tap reported':
        'Tropfender Wasserhahn in der Küche gemeldet',
    'Plumber booked for next week': 'Installateur für nächste Woche bestellt',
    'Plan downgrade confirmed': 'Wechsel in kleineren Tarif bestätigt',
    'New plan starts next billing cycle':
        'Neuer Tarif ab dem nächsten Abrechnungszeitraum',
    'Asked for refund of late fee': 'Erstattung der Mahngebühr erbeten',
    'Late fee waived as a one-off': 'Mahngebühr einmalig erlassen',
    'Bin replacement requested': 'Neue Mülltonne beantragt',
    'New bin delivered within 10 days': 'Neue Tonne innerhalb von 10 Tagen',
    'Moved to monthly billing': 'Auf monatliche Abrechnung umgestellt',
  },
  'es': {
    'BrightSure Insurance': 'BrightSure Seguros',
    'Northside Property Management': 'Administración de Fincas Norte',
    'City Council': 'Ayuntamiento',
    'Disputed estimated meter reading':
        'Reclamada una lectura estimada del contador',
    'Bill to be re-issued from an actual reading':
        'Factura reemitida con una lectura real',
    'Refund for duplicate card charge':
        'Reembolso de un cargo duplicado en la tarjeta',
    'Refund within 5 business days': 'Reembolso en 5 días hábiles',
    'Revised home insurance quote promised':
        'Prometido un nuevo presupuesto del seguro de hogar',
    'New quote emailed by Friday':
        'Nuevo presupuesto por correo antes del viernes',
    'Leaking kitchen tap reported': 'Avisada una fuga en el grifo de la cocina',
    'Plumber booked for next week':
        'Fontanero reservado para la semana que viene',
    'Plan downgrade confirmed': 'Confirmado el cambio a una tarifa más baja',
    'New plan starts next billing cycle':
        'La nueva tarifa empieza en el próximo ciclo de facturación',
    'Asked for refund of late fee':
        'Pedido el reembolso del recargo por demora',
    'Late fee waived as a one-off':
        'Recargo por demora anulado de forma excepcional',
    'Bin replacement requested': 'Solicitado un contenedor nuevo',
    'New bin delivered within 10 days': 'Contenedor nuevo en 10 días',
    'Moved to monthly billing': 'Cambio a facturación mensual',
  },
  'fr': {
    'BrightSure Insurance': 'BrightSure Assurances',
    'Northside Property Management': 'Gestion Immobilière Nord',
    'City Council': 'Mairie',
    'Disputed estimated meter reading':
        'Contestation d’un relevé de compteur estimé',
    'Bill to be re-issued from an actual reading':
        'Facture réémise sur un relevé réel',
    'Refund for duplicate card charge':
        'Remboursement d’un double débit par carte',
    'Refund within 5 business days': 'Remboursement sous 5 jours ouvrés',
    'Revised home insurance quote promised':
        'Nouveau devis d’assurance habitation promis',
    'New quote emailed by Friday': 'Nouveau devis par e-mail d’ici vendredi',
    'Leaking kitchen tap reported': 'Fuite du robinet de la cuisine signalée',
    'Plumber booked for next week': 'Plombier prévu la semaine prochaine',
    'Plan downgrade confirmed': 'Passage à un forfait inférieur confirmé',
    'New plan starts next billing cycle':
        'Nouveau forfait au prochain cycle de facturation',
    'Asked for refund of late fee':
        'Demande de remboursement des frais de retard',
    'Late fee waived as a one-off':
        'Frais de retard annulés exceptionnellement',
    'Bin replacement requested': 'Demande de remplacement de la poubelle',
    'New bin delivered within 10 days':
        'Nouvelle poubelle livrée sous 10 jours',
    'Moved to monthly billing': 'Passage à la facturation mensuelle',
  },
  'it': {
    'BrightSure Insurance': 'BrightSure Assicurazioni',
    'Northside Property Management': 'Amministrazione Condominio Nord',
    'City Council': 'Comune',
    'Disputed estimated meter reading':
        'Contestata la lettura stimata del contatore',
    'Bill to be re-issued from an actual reading':
        'Bolletta da riemettere con una lettura reale',
    'Refund for duplicate card charge':
        'Rimborso per addebito doppio sulla carta',
    'Refund within 5 business days': 'Rimborso entro 5 giorni lavorativi',
    'Revised home insurance quote promised':
        'Promesso un nuovo preventivo per l’assicurazione casa',
    'New quote emailed by Friday': 'Nuovo preventivo via email entro venerdì',
    'Leaking kitchen tap reported':
        'Segnalata una perdita del rubinetto in cucina',
    'Plumber booked for next week':
        'Idraulico prenotato per la prossima settimana',
    'Plan downgrade confirmed': 'Confermato il passaggio a un piano inferiore',
    'New plan starts next billing cycle':
        'Il nuovo piano parte dal prossimo ciclo di fatturazione',
    'Asked for refund of late fee': 'Chiesto il rimborso della mora',
    'Late fee waived as a one-off': 'Mora annullata in via eccezionale',
    'Bin replacement requested': 'Richiesta la sostituzione del bidone',
    'New bin delivered within 10 days':
        'Nuovo bidone consegnato entro 10 giorni',
    'Moved to monthly billing': 'Passato alla fatturazione mensile',
  },
  'ko': {
    'BrightSure Insurance': 'BrightSure 보험',
    'Northside Property Management': '노스사이드 부동산관리',
    'City Council': '시청',
    'Priya': '지은',
    'Marcus': '민준',
    'Alex Chen': '서연',
    'Dana': '하늘',
    'Tom': '도윤',
    'Disputed estimated meter reading': '추정 검침 요금에 이의 제기',
    'Bill to be re-issued from an actual reading': '실제 검침으로 요금 재발행 예정',
    'Refund for duplicate card charge': '카드 중복 결제 환불',
    'Refund within 5 business days': '영업일 기준 5일 이내 환불',
    'Revised home insurance quote promised': '주택 보험 새 견적 약속받음',
    'New quote emailed by Friday': '금요일까지 새 견적 이메일 발송',
    'Leaking kitchen tap reported': '주방 수도꼭지 누수 신고',
    'Plumber booked for next week': '다음 주 배관공 방문 예약',
    'Plan downgrade confirmed': '요금제 하향 변경 확인',
    'New plan starts next billing cycle': '다음 청구 주기부터 새 요금제 적용',
    'Asked for refund of late fee': '연체료 환불 요청',
    'Late fee waived as a one-off': '연체료 일회성 면제',
    'Bin replacement requested': '쓰레기통 교체 요청',
    'New bin delivered within 10 days': '10일 이내 새 쓰레기통 배송',
    'Moved to monthly billing': '월별 청구로 변경',
  },
  'pt': {
    'BrightSure Insurance': 'BrightSure Seguros',
    'Northside Property Management': 'Administradora Norte Imóveis',
    'City Council': 'Prefeitura',
    'Disputed estimated meter reading':
        'Contestada a leitura estimada do medidor',
    'Bill to be re-issued from an actual reading':
        'Conta será reemitida com leitura real',
    'Refund for duplicate card charge':
        'Reembolso de cobrança duplicada no cartão',
    'Refund within 5 business days': 'Reembolso em até 5 dias úteis',
    'Revised home insurance quote promised':
        'Prometida nova cotação do seguro residencial',
    'New quote emailed by Friday': 'Nova cotação por e-mail até sexta',
    'Leaking kitchen tap reported':
        'Vazamento na torneira da cozinha informado',
    'Plumber booked for next week': 'Encanador agendado para a próxima semana',
    'Plan downgrade confirmed': 'Troca para um plano menor confirmada',
    'New plan starts next billing cycle':
        'Novo plano começa no próximo ciclo de cobrança',
    'Asked for refund of late fee': 'Pedido o reembolso da multa por atraso',
    'Late fee waived as a one-off':
        'Multa por atraso cancelada excepcionalmente',
    'Bin replacement requested': 'Pedida a troca da lixeira',
    'New bin delivered within 10 days': 'Nova lixeira entregue em até 10 dias',
    'Moved to monthly billing': 'Mudança para cobrança mensal',
  },
};
