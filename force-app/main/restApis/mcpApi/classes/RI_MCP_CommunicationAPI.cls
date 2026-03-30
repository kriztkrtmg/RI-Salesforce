/**
 * @description       : MCP REST endpoint for communication features. Routes GET and POST requests
 *                      to RI_MessagingController based on the URL path suffix.
 *                        GET  /api/v2/mcp/communication/messages/{recordId}  -> getRecentMessages
 *                        GET  /api/v2/mcp/communication/contacts/{recordId}  -> getContacts
 *                        GET  /api/v2/mcp/communication/templates             -> getSMSTemplates
 *                        POST /api/v2/mcp/communication/sms                  -> sendTwilioSMS
 * @author            : MCP Integration
 * @group             : MCP API
 * @last modified on  : 03-23-2026
 **/
@RESTResource(urlMapping='/api/v2/mcp/communication/*')
global with sharing class RI_MCP_CommunicationAPI {
    private static final String BASE_PATH = '/api/v2/mcp/communication';
    private static final String RESOURCE_MESSAGES = 'messages';
    private static final String RESOURCE_CONTACTS = 'contacts';
    private static final String RESOURCE_TEMPLATES = 'templates';
    private static final String RESOURCE_SMS = 'sms';

    /** @description Request body for sending an SMS message. */
    public class SMSRequest {
        public String toNumber;
        public String messageBody;
        public String recordId;
    }

    /**
     * @description Routes GET requests to the appropriate messaging retrieval method.
     *   GET /api/v2/mcp/communication/messages/{recordId} -> getRecentMessages
     *   GET /api/v2/mcp/communication/contacts/{recordId} -> getContacts
     *   GET /api/v2/mcp/communication/templates           -> getSMSTemplates
     */
    @HttpGet
    global static void doGet() {
        try {
            String requestUri = RestContext.request.requestURI;
            Logger.info('MCP Communication GET request URI: ' + requestUri);

            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            // Remove leading slash and split into segments
            if (pathSuffix.startsWith('/')) {
                pathSuffix = pathSuffix.substring(1);
            }
            List<String> segments = pathSuffix.split('/');

            if (segments.isEmpty() || String.isBlank(segments[0])) {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Resource not specified.');
                return;
            }

            String resource = segments[0];

            if (RESOURCE_MESSAGES.equals(resource)) {
                if (segments.size() < 2 || String.isBlank(segments[1])) {
                    sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'recordId is required.');
                    return;
                }
                handleGetMessages(segments[1]);
            } else if (RESOURCE_CONTACTS.equals(resource)) {
                if (segments.size() < 2 || String.isBlank(segments[1])) {
                    sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'recordId is required.');
                    return;
                }
                handleGetContacts(segments[1]);
            } else if (RESOURCE_TEMPLATES.equals(resource)) {
                handleGetTemplates();
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown resource: ' + resource);
            }
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Communication GET service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Communication GET unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    /**
     * @description Routes POST requests to the appropriate messaging action method.
     *   POST /api/v2/mcp/communication/sms -> sendTwilioSMS
     */
    @HttpPost
    global static void doPost() {
        try {
            String requestUri = RestContext.request.requestURI;
            String body = RestContext.request.requestBody != null ? RestContext.request.requestBody.toString() : null;

            Logger.info('MCP Communication POST request URI: ' + requestUri);

            if (String.isBlank(body)) {
                sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Request body is required.');
                return;
            }

            String pathSuffix = requestUri.substringAfter(BASE_PATH).trim();
            if (pathSuffix.startsWith('/')) {
                pathSuffix = pathSuffix.substring(1);
            }
            List<String> segments = pathSuffix.split('/');
            String resource = segments.isEmpty() ? '' : segments[0];

            if (RESOURCE_SMS.equals(resource)) {
                handleSendSms(body);
            } else {
                sendErrorResponse(RI_ResponseCode.NOT_FOUND, 'Unknown resource: ' + resource);
            }
        } catch (JSONException ex) {
            Logger.error('MCP Communication POST JSON parse error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'Invalid request body: ' + ex.getMessage());
        } catch (RI_ServiceException ex) {
            Logger.error('MCP Communication POST service error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, ex.getMessage());
        } catch (Exception ex) {
            Logger.error('MCP Communication POST unexpected error: ' + ex.getMessage());
            sendErrorResponse(RI_ResponseCode.SERVER_ERROR, ex.getMessage());
        } finally {
            Logger.saveLog();
        }
    }

    private static void handleGetMessages(String recordIdStr) {
        Id recordId = Id.valueOf(recordIdStr);
        // Call internal method directly to avoid AuraHandledException from @AuraEnabled wrapper
        List<Event> messages = RI_MessagingController.getRecentMessagesInternal(recordId);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(messages);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetContacts(String recordIdStr) {
        Id recordId = Id.valueOf(recordIdStr);
        List<Contact> contacts = RI_MessagingController.getContacts(recordId);
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(contacts);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleGetTemplates() {
        // Call internal method directly to avoid AuraHandledException from @AuraEnabled wrapper
        List<SMS_Template__c> templates = RI_MessagingController.getSMSTemplatesInternal();
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage(RI_ApiResponseHelper.SUCCESS_MESSAGE);
        resp.setData(templates);
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void handleSendSms(String body) {
        SMSRequest smsReq = (SMSRequest) JSON.deserialize(body, SMSRequest.class);
        if (
            smsReq == null ||
            String.isBlank(smsReq.toNumber) ||
            String.isBlank(smsReq.messageBody) ||
            String.isBlank(smsReq.recordId)
        ) {
            sendErrorResponse(RI_ResponseCode.BAD_REQUEST, 'toNumber, messageBody, and recordId are required.');
            return;
        }
        // Call RI_TwilioService directly to avoid RI_ServiceException from @AuraEnabled wrapper
        RI_TwilioService.sendSMS(smsReq.toNumber, smsReq.messageBody, Id.valueOf(smsReq.recordId));
        RI_SuccessResponse resp = new RI_SuccessResponse(RI_ResponseCode.OK);
        resp.setMessage('SMS sent successfully.');
        RI_ApiResponseHelper.setResponse(resp);
    }

    private static void sendErrorResponse(RI_ResponseCode responseCode, String message) {
        Logger.error('MCP Communication error response [' + responseCode.getCode() + ']: ' + message);
        RI_SuccessResponse resp = new RI_SuccessResponse(responseCode);
        resp.setMessage(message);
        RI_ApiResponseHelper.setResponse(resp);
    }
}
