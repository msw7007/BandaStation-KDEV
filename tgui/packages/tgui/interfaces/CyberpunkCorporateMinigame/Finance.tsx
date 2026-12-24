import { useBackend } from '../../backend';

type Payment = {
  sender: string;
  recipient: string;
  amount: number;
  marked: boolean;
};

type FinanceData = {
  progress: number;
  errors: number;
  finance: {
    funds: Record<string, number>;
    payments: Payment[];
    trail: string[];
    payout: boolean;
    mismatch: boolean;
  };
};

const cyan = '#52e7ff';
const amber = '#ffd276';
const red = '#ff7384';

export const Finance = () => {
  const { act, data } = useBackend<FinanceData>();
  const { funds, payments, trail, payout, mismatch } = data.finance;
  const selected = payments.filter((payment) => payment.marked);
  const round = data.progress;

  return (
    <div className="StyleGuide__blockShell" style={{ gap: '8px' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between' }}>
        <b style={{ color: cyan }}>
          БЭНЬ / {payout ? 'КОНЕЧНЫЙ ПОЛУЧАТЕЛЬ' : 'ЖУРНАЛ ПЕРЕВОДОВ'}
        </b>
        <b style={{ color: data.errors ? red : amber }}>
          Ошибки · {data.errors} / 3
        </b>
      </div>
      <div>
        {payout
          ? 'Укажите получателя всей суммы. Сверьте счёт отправителя и размер выплаты.'
          : 'Отметьте переводы с указанных счетов. С каждого должна уйти ровно его сумма, иногда частями. Остальные переводы пропустите.'}
      </div>
      {trail.length > 0 && (
        <div style={{ color: '#95b7c8', fontFamily: 'monospace' }}>
          {trail.join(' → ')} → <b style={{ color: cyan }}>текущие счета</b>
        </div>
      )}
      <div style={{ display: 'flex', gap: '6px' }}>
        {Object.entries(funds).map(([account, balance]) => {
          const total = selected.reduce(
            (sum, p) => sum + (p.sender === account ? p.amount : 0),
            0,
          );
          return (
            <div
              key={account}
              style={{
                flex: 1,
                padding: '7px 9px',
                background: '#0d2b37',
                borderLeft: '3px solid ' + cyan,
                fontFamily: 'monospace',
              }}
            >
              <b style={{ color: cyan }}>{account}</b>
              <span style={{ float: 'right', color: total > balance ? red : amber }}>
                {total} / {balance} кр.
              </span>
            </div>
          );
        })}
      </div>
      <div
        style={{
          display: 'grid',
          gridTemplateColumns: 'repeat(3, 1fr)',
          gap: '6px',
        }}
      >
        {payments.map(({ sender, recipient, amount, marked }, i) => (
          <button
            type="button"
            key={sender + recipient}
            aria-pressed={!!marked}
            style={{
              fontFamily: 'monospace',
              fontSize: '13px',
              padding: '7px',
              lineHeight: '18px',
              border: marked ? '1px solid ' + cyan : '1px solid #346075',
              background: marked ? '#114655' : '#091821',
              color: marked ? cyan : '#d1e6f0',
              cursor: 'pointer',
            }}
            onClick={() => act('finance_toggle', { round, index: i + 1 })}
          >
            <div>
              {sender} → <b>{recipient}</b>
            </div>
            <b style={{ color: marked ? cyan : amber }}>
              {marked ? '✓ ' : ''}
              {amount} кр.
            </b>
          </button>
        ))}
      </div>
      <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
        <span style={{ color: mismatch ? red : '#95b7c8' }}>
          {mismatch
            ? 'Счёт или сумма не совпадают. Проверьте выбор.'
            : payout
              ? 'Выберите одну выплату'
              : 'Отмечено переводов · ' + selected.length}
        </span>
        <button
          type="button"
          className="StyleGuide__cutButton StyleGuide__cutButton--cyan-dark"
          style={{ marginLeft: 'auto', opacity: selected.length ? 1 : 0.5 }}
          disabled={!selected.length}
          onClick={() => act('finance_confirm', { round })}
        >
          {payout ? 'Назвать получателя' : 'Сверить переводы'}
        </button>
      </div>
    </div>
  );
};
