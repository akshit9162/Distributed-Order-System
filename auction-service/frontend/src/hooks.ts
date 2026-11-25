import { useCallback, useEffect, useState } from 'react';
import { json } from './api.ts';
import { isSettled } from './tracker.ts';
import type { Auction, Bid, OrderTracking } from './types.ts';

// Re-renders every `ms` milliseconds; drives the countdown.
export function useNow(ms: number): number {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    const t = setInterval(() => setNow(Date.now()), ms);
    return () => clearInterval(t);
  }, [ms]);
  return now;
}

// Open auctions, refreshed every 5 s and on demand (after creating one or when a viewed auction changes).
export function useOpenAuctions(): [Auction[], () => Promise<void>] {
  const [auctions, setAuctions] = useState<Auction[]>([]);
  const refresh = useCallback(async () => {
    const { ok, body } = await json<Auction[]>('/auctions');
    if (ok) setAuctions(body);
  }, []);
  useEffect(() => {
    void refresh();
    const t = setInterval(() => void refresh(), 5000);
    return () => clearInterval(t);
  }, [refresh]);
  return [auctions, refresh];
}

// One auction's public state, kept live over Server-Sent Events. The server pushes it after every accepted bid and
// when the auction closes; EventSource reconnects by itself if the connection drops. It is also fetched once up
// front, so the page never waits for the first push.
export function useLiveAuction(id: string): Auction | null {
  const [auction, setAuction] = useState<Auction | null>(null);
  useEffect(() => {
    let cancelled = false;
    void json<Auction>(`/auctions/${id}`).then(({ ok, body }) => { if (ok && !cancelled) setAuction((a) => a ?? body); });
    const stream = new EventSource(`/auctions/${id}/stream`);
    stream.addEventListener('auction', (e: MessageEvent<string>) => setAuction(JSON.parse(e.data) as Auction));
    return () => { cancelled = true; stream.close(); };
  }, [id]);
  return auction;
}

// Bid history, reloaded whenever the auction changes (a new bid or closing).
export function useBids(id: string, version: string): Bid[] {
  const [bids, setBids] = useState<Bid[]>([]);
  useEffect(() => {
    let cancelled = false;
    void json<Bid[]>(`/auctions/${id}/bids`).then(({ ok, body }) => { if (ok && !cancelled) setBids(body); });
    return () => { cancelled = true; };
  }, [id, version]);
  return bids;
}

// The winner's order, polled once a second after the auction is SOLD until the SAGA settles.
export function useWinnerOrder(auction: Auction | null): OrderTracking | null {
  const [order, setOrder] = useState<OrderTracking | null>(null);
  const sold = auction?.status === 'SOLD';
  const id = auction?.id;
  useEffect(() => {
    if (!sold || !id) { setOrder(null); return undefined; }
    let timer: ReturnType<typeof setInterval> | undefined;
    let cancelled = false;
    const poll = async () => {
      const { ok, body } = await json<OrderTracking>(`/auctions/${id}/order`);
      if (cancelled || !ok) return;
      setOrder(body);
      if (isSettled(body)) clearInterval(timer);
    };
    void poll();
    timer = setInterval(() => void poll(), 1000);
    return () => { cancelled = true; clearInterval(timer); };
  }, [id, sold]);
  return order;
}
