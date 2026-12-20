import assert from 'node:assert/strict';
import test from 'node:test';
import { parseTolariaCsv } from '../web/app/common/tolaria-csv.js';

const header = 'deck_name,quantity,card_name,role';
test('reads the TOLARIA contract with quoted names, quantities and every section', () => {
  const csv = '\uFEFF' + [header, '"A ""quoted"", deck",1,"Tana, the Bloodsower",commander',
    '"A ""quoted"", deck",1,Tymna the Weaver,commander', '"A ""quoted"", deck",35,Forest,mainboard',
    '"A ""quoted"", deck",1,Fire // Ice,mainboard', '"A ""quoted"", deck",1,Goblin Bombardment,',
    '"A ""quoted"", deck",2,Pyroblast,sideboard', ''].join('\r\n');
  assert.deepEqual(parseTolariaCsv(csv), { name: 'A "quoted", deck', hasCommander: true, total: 41,
    text: 'Commander\n1 Tana, the Bloodsower\n1 Tymna the Weaver\n\nDeck\n35 Forest\n1 Fire // Ice\n1 Goblin Bombardment\n\nSideboard\n2 Pyroblast' });
});
test('handles shuffled columns, extra quoted fields, blank lines and constructed decks', () => {
  assert.deepEqual(parseTolariaCsv(' Role ,notes,quantity,card_name,deck_name\n\nmainboard,"a\nb",4,Lightning Bolt,Test'),
    { name: 'Test', text: 'Deck\n4 Lightning Bolt', total: 4, hasCommander: false });
});
test('rejects malformed or unsupported CSV rather than importing a partial deck', () => {
  for (const [csv, error] of [
    ['Name,Count\nSwamp,1', /TOLARIA/],
    [header, /no cards/],
    [header + ',role\nX,1,Forest,mainboard,sideboard', /TOLARIA/],
    [header + '\nX,1,Forest,mainboard\nY,1,Swamp,mainboard', /Line 3: use one deck/],
    [header + '\nX,0,Forest,mainboard', /quantity/],
    [header + '\nX,1000,Forest,mainboard', /quantity/],
    [header + '\nX,1,Forest,maybe', /role/],
    [header + '\nX,1,"Forest\n1 Plains",mainboard', /card name on one line/],
    [header + '\nX,1,"Forest"xxx,mainboard', /quoting/],
    [header + '\nX,1,"Forest,mainboard', /quoting/],
    [header + '\nX,1,Forest', /fields/],
    [header + '\nX,2,Tymna the Weaver,commander', /one copy/],
    [header + '\nX,1,Tymna the Weaver,commander\nX,1,Tymna the Weaver,commander', /duplicate/]
  ]) assert.throws(() => parseTolariaCsv(csv), error);
});
