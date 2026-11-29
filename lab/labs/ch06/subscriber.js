// 실습 6: 시험 가입자 1명을 mongo 첫 기동 때 넣는다 (2026-11-27 노트북 검증에서 추가).
// gradiant/open5gs:2.7.6 이미지에 open5gs-dbctl이 없어서, dbctl의 add와 같은 문서를 직접 만든다.
// K는 TS 35.208 시험 세트 1, OPc는 UERANSIM 기본 설정의 값이다. ue.yaml과 짝을 이룬다.
db = db.getSiblingDB('open5gs');
db.subscribers.insertOne({
  schema_version: NumberInt(1),
  imsi: '999700000000001',
  msisdn: [], imeisv: [], mme_host: [], mm_realm: [], purge_flag: [],
  slice: [{
    sst: NumberInt(1), default_indicator: true,
    session: [{
      name: 'internet', type: NumberInt(3),
      qos: { index: NumberInt(9), arp: { priority_level: NumberInt(8), pre_emption_capability: NumberInt(1), pre_emption_vulnerability: NumberInt(1) } },
      ambr: { downlink: { value: NumberInt(1), unit: NumberInt(3) }, uplink: { value: NumberInt(1), unit: NumberInt(3) } },
      pcc_rule: []
    }]
  }],
  security: { k: '465B5CE8B199B49FAA5F0A2EE238A6BC', op: null, opc: 'E8ED289DEBA952E4283B54E88E6183CA', amf: '8000', sqn: NumberLong(1) },
  ambr: { downlink: { value: NumberInt(1), unit: NumberInt(3) }, uplink: { value: NumberInt(1), unit: NumberInt(3) } },
  access_restriction_data: 32, network_access_mode: 0, subscriber_status: 0,
  operator_determined_barring: 0, subscribed_rau_tau_timer: 12, __v: 0
});
print('가입자 등록: imsi-999700000000001');
