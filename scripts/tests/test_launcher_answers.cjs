const assert=require('node:assert/strict');
const fs=require('node:fs');
const path=require('node:path');
const vm=require('node:vm');
const root=path.join(__dirname,'../..');
// The engine is a QML JavaScript library; run it without its pragma.
const source=fs.readFileSync(path.join(root,'modules/bar/LauncherAnswers.js'),'utf8').replace(/^\.pragma library/,'');
const answers=vm.createContext({});
vm.runInContext(source,answers);
const emoji=JSON.parse(fs.readFileSync(path.join(root,'assets/emoji.json'),'utf8'));

// Sums.
assert.equal(answers.calculate('12*7').title,'84');
assert.equal(answers.calculate('12 × 7 + 1').copy,'85');
assert.equal(answers.calculate('2^10').title,'1,024');
assert.equal(answers.calculate('(1+2)*3').title,'9');
assert.equal(answers.calculate('-3 + 5').title,'2');
assert.equal(answers.calculate('15% of 80').title,'12');
assert.equal(answers.calculate('sqrt(2)').copy,'1.41421356237');
assert.equal(answers.calculate('sin(30)').title,'0.5');
assert.equal(answers.calculate('5!').title,'120');
assert.equal(answers.calculate('1,000 * 3').title,'3,000');
assert.equal(answers.calculate('0.1+0.2').title,'0.3');
assert.equal(answers.calculate('= 2*pi').copy,'6.28318530718');
// Not sums: words, lone numbers, half-typed sums, anything that isn't maths.
for (const query of ['firefox','42','e','2*','1/0','sin cos','alert(1)','constructor','12 apples'])
    assert.equal(answers.calculate(query),null,query);

// Conversions.
assert.equal(answers.convert('5 km in miles').title,'3.10685596119 mi');
assert.equal(answers.convert('100f to c').title,'37.7777777778 °C');
assert.equal(answers.convert('0 c in f').copy,'32');
assert.equal(answers.convert('2.5 cups in ml').title,'625 ml');
assert.equal(answers.convert('1 gib in mb').title,'1,073.741824 mb');
assert.equal(answers.convert('90 min to h').title,'1.5 h');
assert.equal(answers.convert('5 km in kg'),null,'different kinds of unit');
assert.equal(answers.convert('5 parsecs in km'),null,'unknown unit');

// Emoji: the plain match first.
assert.equal(answers.findEmoji('heart',emoji)[0].emoji,'❤️');
assert.equal(answers.findEmoji('fire',emoji)[0].emoji,'🔥');
assert.equal(answers.findEmoji('thumbs up',emoji)[0].emoji,'👍');
assert.equal(answers.findEmoji(':party',emoji)[0].emoji,'🎉');
assert.ok(answers.findEmoji('heart',emoji).length<=8);
assert.equal(answers.findEmoji('x',emoji).length,0,'one letter is too little');

// Settings pages, by title or by what people call them.
assert.equal(answers.findPages('bluetooth')[0].id,'devices');
assert.equal(answers.findPages('wallp')[0].id,'appearance');
assert.equal(answers.findPages('dnd')[0].id,'modes');
assert.equal(answers.findPages('zz').length,0);
const settings=fs.readFileSync(path.join(root,'modules/settings/SettingsApp.qml'),'utf8');
for (const page of answers.PAGES) assert.ok(settings.includes('{id:"'+page.id+'"'),'Settings has a '+page.id+' page');

// Together.
const all=answers.answer('7*6',emoji);
assert.equal(all.result.title,'42');
console.log('Launcher answers tests passed.');
