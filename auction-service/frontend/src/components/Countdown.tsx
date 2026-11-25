import { remaining } from '../api.ts';
import { useNow } from '../hooks.ts';
import type { Auction } from '../types.ts';

export default function Countdown({ auction }: { auction: Auction }) {
  const now = useNow(250);
  if (auction.status !== 'OPEN') return <div className="timer ended">Ended</div>;
  const { text, soon } = remaining(auction.endsAt, now);
  return <div className={soon ? 'timer soon' : 'timer'} aria-live="off">{text}</div>;
}
