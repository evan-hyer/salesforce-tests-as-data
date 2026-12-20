import { createElement } from 'lwc';
import { setImmediate } from 'timers';
import Panel from 'c/caseHandoffPanel';
import escalate from '@salesforce/apex/CaseHandoff.escalate';
import { notifyRecordUpdateAvailable } from 'lightning/uiRecordApi';

jest.mock('@salesforce/apex/CaseHandoff.escalate', () => ({ default: jest.fn() }), { virtual: true });

const flush = () => new Promise(resolve => setImmediate(resolve));
function mount() {
    const panel = createElement('c-case-handoff-panel', { is: Panel });
    panel.recordId = 'case-a';
    document.body.appendChild(panel);
    const button = panel.shadowRoot.querySelector('lightning-button');
    const status = () => panel.shadowRoot.querySelector('[role="status"]').textContent;
    return { panel, button, status };
}
afterEach(() => {
    document.body.replaceChildren();
    escalate.mockReset();
    jest.clearAllMocks();
});

it('submits once while pending and refreshes the transferred Case', async () => {
    let finish;
    escalate.mockReturnValueOnce(new Promise(resolve => { finish = resolve; }));
    const { button, status } = mount();
    button.click();
    button.click();
    await Promise.resolve();
    expect(button.disabled).toBe(true);
    expect(escalate).toHaveBeenCalledTimes(1);
    expect(escalate).toHaveBeenCalledWith({ caseId: 'case-a' });
    finish('routed');
    await flush();
    expect(status()).toContain('callback is due today');
    expect(notifyRecordUpdateAvailable).toHaveBeenCalledWith([{ recordId: 'case-a' }]);
    expect(button.disabled).toBe(false);
});

it.each([
    ['alreadyRouted', 'already owns'],
    ['closed', 'closed'],
    ['notOwner', 'current case owner'],
    ['standardPriority', 'High priority']
])('explains %s without refreshing', async (result, phrase) => {
    escalate.mockResolvedValueOnce(result);
    const { button, status } = mount();
    button.click();
    await flush();
    expect(status()).toContain(phrase);
    expect(notifyRecordUpdateAvailable).not.toHaveBeenCalled();
});

it('hides server details and permits retry', async () => {
    escalate.mockRejectedValueOnce(new Error('internal')).mockResolvedValueOnce('closed');
    const { button, status } = mount();
    button.click();
    await flush();
    expect(status()).toContain('check your access');
    expect(status()).not.toContain('internal');
    button.click();
    await flush();
    expect(status()).toContain('closed');
});

it('does not show an earlier Case result after navigation', async () => {
    let finish;
    escalate.mockReturnValueOnce(new Promise(resolve => { finish = resolve; })).mockResolvedValueOnce('closed');
    const { panel, button, status } = mount();
    button.click();
    panel.recordId = 'case-b';
    await Promise.resolve();
    button.click();
    await flush();
    finish('routed');
    await flush();
    expect(status()).toContain('closed');
    expect(notifyRecordUpdateAvailable).toHaveBeenCalledWith([{ recordId: 'case-a' }]);
});

it('does not submit without a Case context', async () => {
    const { panel, button } = mount();
    panel.recordId = undefined;
    await Promise.resolve();
    expect(button.disabled).toBe(true);
    button.click();
    expect(escalate).not.toHaveBeenCalled();
});

it('distinguishes refresh failure from transfer failure', async () => {
    escalate.mockResolvedValueOnce('routed');
    notifyRecordUpdateAvailable.mockRejectedValueOnce(new Error('cache unavailable'));
    const { button, status } = mount();
    button.click();
    await flush();
    expect(status()).toContain('Sent to Tier 2');
    expect(status()).toContain('Refresh the page');
    expect(button.disabled).toBe(false);
    expect(escalate).toHaveBeenCalledTimes(1);
});
