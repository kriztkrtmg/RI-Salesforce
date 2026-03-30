import { createElement } from 'lwc';
import EmailSender from 'c/ri_SendEmail';
import sendEmail from '@salesforce/apex/RI_EmailController.sendEmail';
import getCurrentUserEmail from '@salesforce/apex/RI_EmailController.getCurrentUserEmail';
import getContactsForRecord from '@salesforce/apex/RI_EmailController.getContactsForRecord';
import getEmailFolders from '@salesforce/apex/RI_EmailController.getEmailFolders';
import getEmailTemplates from '@salesforce/apex/RI_EmailController.getEmailTemplates';

jest.mock('@salesforce/apex/RI_EmailController.sendEmail', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getCurrentUserEmail', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getContactsForRecord', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getEmailFolders', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getEmailTemplates', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getMortgageContacts', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getEmailTemplateContent', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.removeFile', () => jest.fn(), { virtual: true });
jest.mock('@salesforce/apex/RI_EmailController.getEmailTemplateAlert', () => jest.fn(), { virtual: true });
jest.mock('c/ri_SendEmailUtils', () => ({ convertToParagraphBasedHtml: (html) => html }), { virtual: true });
jest.mock('c/ri__aiEmailComposer', () => ({}), { virtual: true });

const MOCK_USER_EMAIL = 'agent@renegadeinsurance.com';
const MOCK_CONTACTS = [{ Id: 'c001', Name: 'Jane Doe', Email: 'jane@example.com' }];
const MOCK_FOLDERS = [{ id: 'f001', name: 'General' }];

function setupApexMocks() {
    getCurrentUserEmail.mockResolvedValue(MOCK_USER_EMAIL);
    getContactsForRecord.mockResolvedValue(MOCK_CONTACTS);
    getEmailFolders.mockResolvedValue(MOCK_FOLDERS);
    getEmailTemplates.mockResolvedValue([]);
}

function createComponent(props = {}) {
    const element = createElement('c-ri-send-email', { is: EmailSender });
    element.recordId = props.recordId || 'a001';
    if (props.embeddedMode !== undefined) element.embeddedMode = props.embeddedMode;
    document.body.appendChild(element);
    return element;
}

describe('c-ri-send-email', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    describe('email send failure', () => {
        it('displays inline error inside the modal when sendEmail Apex call fails', async () => {
            // Arrange
            setupApexMocks();
            sendEmail.mockRejectedValue({ body: { message: 'SendEmail failed. First exception on row 0; first error: INSUFFICIENT_ACCESS_ON_CROSS_REFERENCE_ENTITY' } });

            const element = createComponent({ embeddedMode: true });
            await Promise.resolve(); // flush connectedCallback promises

            // Set required fields so validation passes and we reach the Apex call
            element.selectedContactId = 'c001';
            element.fromAddress = MOCK_USER_EMAIL;
            element.selectedTemplateId = 't001';

            // Act — invoke _sendEmail
            element._sendEmail();
            await Promise.resolve(); // flush promise microtasks
            await Promise.resolve();

            // Assert — submitError should be set to a user-friendly message
            expect(element.submitError).toBe(
                'Email failed to send. Please contact your administrator if the issue persists.'
            );
        });

        it('keeps the modal open after a failed sendEmail in non-embedded mode', async () => {
            // Arrange
            setupApexMocks();
            sendEmail.mockRejectedValue({ body: { message: 'INSUFFICIENT_ACCESS_ON_CROSS_REFERENCE_ENTITY' } });

            const element = createComponent({ embeddedMode: false });
            await Promise.resolve();

            // Open modal
            element.openModal();
            await Promise.resolve();
            expect(element.isModalOpen).toBe(true);

            element.selectedContactId = 'c001';
            element.fromAddress = MOCK_USER_EMAIL;
            element.selectedTemplateId = 't001';

            // Act
            element._sendEmail();
            await Promise.resolve();
            await Promise.resolve();

            // Assert — modal must remain open so the user can see the inline error
            expect(element.isModalOpen).toBe(true);
        });

        it('clears isLoading after a failed sendEmail', async () => {
            // Arrange
            setupApexMocks();
            sendEmail.mockRejectedValue({ body: { message: 'error' } });

            const element = createComponent({ embeddedMode: true });
            await Promise.resolve();

            element.selectedContactId = 'c001';
            element.fromAddress = MOCK_USER_EMAIL;
            element.selectedTemplateId = 't001';

            // Act
            element._sendEmail();
            await Promise.resolve();
            await Promise.resolve();

            // Assert — loading spinner must be cleared even on failure
            expect(element.isLoading).toBe(false);
        });
    });

    describe('email send success', () => {
        it('closes the modal after a successful sendEmail in non-embedded mode', async () => {
            // Arrange
            setupApexMocks();
            sendEmail.mockResolvedValue(undefined);

            const element = createComponent({ embeddedMode: false });
            await Promise.resolve();

            element.openModal();
            await Promise.resolve();
            expect(element.isModalOpen).toBe(true);

            element.selectedContactId = 'c001';
            element.fromAddress = MOCK_USER_EMAIL;
            element.selectedTemplateId = 't001';

            // Act
            element._sendEmail();
            await Promise.resolve();
            await Promise.resolve();

            // Assert — modal closes on success
            expect(element.isModalOpen).toBe(false);
        });

        it('dispatches closeparentmodal event after successful send in embedded mode', async () => {
            // Arrange
            setupApexMocks();
            sendEmail.mockResolvedValue(undefined);

            const element = createComponent({ embeddedMode: true });
            await Promise.resolve();

            const closeHandler = jest.fn();
            element.addEventListener('closeparentmodal', closeHandler);

            element.selectedContactId = 'c001';
            element.fromAddress = MOCK_USER_EMAIL;
            element.selectedTemplateId = 't001';

            // Act
            element._sendEmail();
            await Promise.resolve();
            await Promise.resolve();

            // Assert
            expect(closeHandler).toHaveBeenCalledTimes(1);
        });
    });

    describe('pre-send validation', () => {
        it('sets submitError when no recipient is selected', async () => {
            // Arrange
            setupApexMocks();
            const element = createComponent({ embeddedMode: true });
            await Promise.resolve();

            element.fromAddress = MOCK_USER_EMAIL;
            element.selectedTemplateId = 't001';
            // selectedContactId intentionally left blank

            // Act
            element._sendEmail();

            // Assert
            expect(element.submitError).toBe('Recipient is required.');
            expect(sendEmail).not.toHaveBeenCalled();
        });
    });
});
