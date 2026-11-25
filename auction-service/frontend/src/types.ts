// The auction-service API, mirrored from dto/Dtos.java and client/OrderTrackingClient.java.
// Jackson writes BigDecimal as a JSON number, Instant as an ISO-8601 string and UUID as a string.

export type AuctionStatus = 'OPEN' | 'SOLD' | 'UNSOLD';

export interface Auction {
  id: string;
  title: string;
  productId: string;
  sellerId: string;
  startPrice: number;
  currentPrice: number;
  minimumNextBid: number | null;
  leaderId: string | null;
  bidCount: number;
  endsAt: string;
  status: AuctionStatus;
}

export type BidOutcome = 'LEADING' | 'MAX_RAISED' | 'OUTBID' | 'TOO_LOW' | 'AUCTION_CLOSED' | 'OWN_AUCTION';

// What POST /auctions/{id}/bids returns; on a validation error the body is { error } instead.
export interface BidResult {
  outcome?: BidOutcome;
  leading?: boolean;
  currentPrice?: number;
  minimumNextBid?: number | null;
  bidCount?: number;
  duplicate?: boolean;
  error?: string;
}

export interface Bid {
  bidderId: string;
  priceAfter: number;
  outcome: 'LEADING' | 'MAX_RAISED' | 'OUTBID' | 'TOO_LOW';
  sequence: number;
  placedAt: string;
}

// Statuses the order SAGA moves through in order-service.
export type OrderStatus =
  | 'PENDING' | 'INVENTORY_RESERVED' | 'PAYMENT_CONFIRMED' | 'COMPLETED'
  | 'INVENTORY_REJECTED' | 'PAYMENT_REJECTED' | 'ROLLING_BACK' | 'ROLLED_BACK';

export interface OrderTracking {
  state: 'FOUND' | 'NOT_CREATED_YET' | 'ORDER_SERVICE_UNAVAILABLE';
  orderId: string | null;
  orderStatus: OrderStatus | null;
  updatedAt: string | null;
}

export interface CreateAuctionForm {
  title: string;
  startPrice: string;
  durationSeconds: string;
}

// What the page shows after a bid: a banner, an inline hint, or both.
export interface BidMessage {
  banner?: 'win' | 'lose';
  text?: string;
  hint?: string;
}

export type Mark = 'done' | 'active' | 'failed' | '';
