declare const unit: unique symbol;

/** An amount of money or of coins, never below zero, counted in parts of 0.00000001. Only this file makes one. */
export type Amount = bigint & { readonly [unit]: "0.00000001" };

/** How this version of the app writes an amount. */
export type AmountFormat = {
  sign: string;
  group: string;
  decimal: string;
  /** The least number of decimals that is shown. More digits are never cut off. */
  decimals: number;
};

export function readAmount(_value: unknown): Amount {
  return 0n as Amount;
}

/** The amount as it stands in a message. */
export function amountText(_amount: Amount): string {
  return "";
}

export function showAmount(_amount: Amount, _format: AmountFormat): string {
  return "";
}
