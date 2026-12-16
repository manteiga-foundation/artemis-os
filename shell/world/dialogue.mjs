// An emulated conversation, not an inference trace. Each turn keeps the reading it
// started with, so the tool result and the last word agree even as the wings refresh.
export const duration = 14000;

export const topics = ['memory', 'processor', 'uptime'];

export function begin(topic, machine, source) {
  if (!machine.ready || (source && (source.status !== 'LOCAL' || !source.valid[topic]))) return null;
  const utc = source ? source.utc : '';
  if (topic === 'memory') {
    const result = machine.memory.text;
    return { topic, utc, question: 'How much memory am I using?', tool: 'Memory', result,
      answer: `Memory in use: ${result}.` };
  }
  if (topic === 'processor') {
    const result = machine.processor.text;
    return { topic, utc, question: 'How busy is the processor?', tool: 'Processor', result,
      answer: `The processor was ${result} busy when you asked.` };
  }
  if (topic === 'uptime') {
    const result = machine.identity.uptime;
    return { topic, utc, question: 'How long has this machine been running?', tool: 'Uptime', result,
      answer: `Time since startup: ${result}.` };
  }
  return null;
}

const steps = [
  [0, 'prompt', 'Receiving prompt'], [1800, 'context', 'Reading context'],
  [3600, 'query', 'Calling tool'], [5400, 'result', 'Tool result'],
  [7200, 'reply', 'Writing reply'], [10000, 'complete', 'Reply complete'],
];

export function frame(turn, ms) {
  let index = 0;
  while (index + 1 < steps.length && ms >= steps[index + 1][0]) index++;
  const [start, route, label] = steps[index];
  const end = index + 1 < steps.length ? steps[index + 1][0] : duration;
  const progress = Math.min(1, Math.max(0, (ms - start) / (end - start)));
  const answer = route === 'complete' ? turn.answer : route === 'reply'
    ? turn.answer.slice(0, Math.ceil(progress * turn.answer.length)) : '';
  const detail = ['You to Artemis', 'This machine', turn.tool, turn.result, answer, answer][index];
  return { question: turn.question, route, label, index, progress, detail, answer };
}
