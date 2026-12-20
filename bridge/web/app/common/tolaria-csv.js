// Convert the TOLARIA / STOCKADE interchange format to an editable Proliferate list.
const required = ['deck_name', 'quantity', 'card_name', 'role'];
const sections = { commander: 'Commander', mainboard: 'Deck', sideboard: 'Sideboard' };

function* records(source) {
  const text = source.replace(/^\uFEFF/, '').replace(/\r\n?/g, '\n');
  let i = 0, line = 1;
  while (i < text.length) {
    const start = line, fields = [];
    while (true) {
      let value = '';
      if (text[i] === '"') {
        i++;
        let closed = false;
        while (i < text.length) {
          const ch = text[i++];
          if (ch === '"') {
            if (text[i] === '"') { value += '"'; i++; }
            else { closed = true; break; }
          } else {
            if (ch === '\n') line++;
            value += ch;
          }
        }
        if (!closed || (i < text.length && text[i] !== ',' && text[i] !== '\n')) {
          throw new Error(`Line ${start}: invalid CSV quoting.`);
        }
      } else {
        const from = i;
        while (i < text.length && text[i] !== ',' && text[i] !== '\n') i++;
        value = text.slice(from, i);
        if (value.includes('"')) throw new Error(`Line ${start}: invalid CSV quoting.`);
      }
      fields.push(value.trim());
      if (text[i] === ',') { i++; continue; }
      if (text[i] === '\n') { i++; line++; }
      break;
    }
    if (fields.some(Boolean)) yield { line: start, fields };
  }
}

export function parseTolariaCsv(source) {
  const rows = records(source);
  const header = rows.next().value?.fields.map(s => s.toLowerCase()) || [];
  const columns = required.map(key => header.indexOf(key));
  if (columns.includes(-1) || required.some(key => header.indexOf(key) !== header.lastIndexOf(key))) {
    throw new Error('Expected a TOLARIA deck export (deck_name, quantity, card_name, role).');
  }
  const blocks = { commander: [], mainboard: [], sideboard: [] };
  let name, total = 0;
  for (const { fields, line } of rows) {
    const [deck, copies, card, rawRole] = columns.map(i => fields[i]);
    if (fields.length !== header.length) throw new Error(`Line ${line}: wrong number of CSV fields.`);
    if (!deck || !card || /[\x00-\x1f\x7f\u0085\u2028\u2029]/.test(deck + card)) {
      throw new Error(`Line ${line}: expected a deck name and a card name on one line.`);
    }
    name ??= deck;
    if (deck.toLowerCase() !== name.toLowerCase()) throw new Error(`Line ${line}: use one deck per CSV.`);
    const quantity = Number(copies);
    if (!/^\+?\d+$/.test(copies) || quantity < 1 || quantity > 999) {
      throw new Error(`Line ${line}: quantity must be a whole number from 1 to 999.`);
    }
    const role = rawRole.toLowerCase() || 'mainboard';
    if (!Object.hasOwn(blocks, role)) throw new Error(`Line ${line}: unknown card role.`);
    if (role === 'commander' && (quantity !== 1 || blocks.commander.length === 2)) {
      throw new Error(`Line ${line}: only one copy of each of up to two commanders is allowed.`);
    }
    if (role === 'commander' && blocks.commander.some(value => value.toLowerCase() === `1 ${card.toLowerCase()}`)) {
      throw new Error(`Line ${line}: duplicate commander.`);
    }
    blocks[role].push(`${quantity} ${card}`);
    total += quantity;
  }
  if (!total) throw new Error('This TOLARIA CSV contains no cards.');
  const text = Object.keys(sections).filter(role => blocks[role].length)
    .map(role => [sections[role], ...blocks[role]].join('\n')).join('\n\n');
  return { name, text, total, hasCommander: blocks.commander.length > 0 };
}
