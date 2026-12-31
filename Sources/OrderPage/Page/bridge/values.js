import { readAmount,             } from "./amount.js";
import { BridgeError } from "./error.js";
import { readFields, readText } from "./fields.js";

export const orderTypes = ["market", "limit"]         ;


/** The languages of the texts, by the codes that the browser uses as well. */
export const languages = ["en", "id", "tr"]         ;




export function readCoinPrice(body         )            {
  const { symbol, price } = readFields(body, "symbol", "price");
  return { symbol: readSymbol(symbol), price: readAmount(price) };
}

function readSymbol(value         )         {
  const symbol = readText(value);
  if (!/^[A-Z]{2,6}$/.test(symbol)) throw new BridgeError("bad_body");
  return symbol;
}
