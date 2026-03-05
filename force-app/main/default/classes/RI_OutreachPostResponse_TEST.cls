/**
 * @description Test class for RI_OutreachPostResponse (DTO / deserialization)
 */
@IsTest
private class RI_OutreachPostResponse_TEST {
    @IsTest
    static void deserialize_fullResponse() {
        String jsonPayload =
            '{' +
            '"agent":{"firstName":"Agent","lastName":"One","displayName":"Agent One","email":"a@test.com","phoneNumber":"555","avatar":"https://x.com/1"},' +
            '"contact":{"firstName":"C","lastName":"U","email":"c@test.com","phoneNumber":"555","gender":"MALE","maritalStatus":"SINGLE"},' +
            '"parentId":"001xx","parentType":"LEAD","outreachRequestId":"0xx","type":"PERSONAL",' +
            '"templates":[{"name":"HOME","id":"pol1"},{"name":"AUTO","id":"pol2"}],' +
            '"link":"https://precis.example.com/form/abc"' +
            '}';
        RI_OutreachPostResponse res = (RI_OutreachPostResponse) JSON.deserialize(
            jsonPayload,
            RI_OutreachPostResponse.class
        );
        System.assertNotEquals(null, res.agent, 'agent should be deserialized');
        System.assertEquals('Agent', res.agent.firstName, 'agent firstName');
        System.assertEquals('a@test.com', res.agent.email, 'agent email');
        System.assertNotEquals(null, res.contact, 'contact should be deserialized');
        System.assertEquals('c@test.com', res.contact.email, 'contact email');
        System.assertEquals('001xx', res.parentId, 'parentId');
        System.assertEquals('LEAD', res.parentType, 'parentType');
        System.assertEquals('0xx', res.outreachRequestId, 'outreachRequestId');
        System.assertEquals('PERSONAL', res.type, 'type');
        System.assertEquals(2, res.templates.size(), 'templates size');
        System.assertEquals('HOME', res.templates[0].name, 'first template name');
        System.assertEquals('pol1', res.templates[0].id, 'first template id');
        System.assertEquals('https://precis.example.com/form/abc', res.link, 'link');
    }

    @IsTest
    static void instantiate_innerClasses() {
        RI_OutreachPostResponse res = new RI_OutreachPostResponse();
        res.agent = new RI_OutreachPostResponse.Agent();
        res.agent.firstName = 'A';
        res.agent.lastName = 'B';
        res.agent.email = 'a@b.com';
        res.contact = new RI_OutreachPostResponse.Contact();
        res.contact.firstName = 'C';
        res.contact.email = 'c@b.com';
        res.templates = new List<RI_OutreachPostResponse.OutreachTemplateItem>();
        RI_OutreachPostResponse.OutreachTemplateItem t = new RI_OutreachPostResponse.OutreachTemplateItem();
        t.name = 'HOME';
        t.id = 'polId';
        res.templates.add(t);
        res.link = 'https://link.com';
        res.parentId = 'pid';
        res.parentType = 'POLICY';
        res.outreachRequestId = 'oid';
        res.type = 'Personal';
        System.assertEquals('A', res.agent.firstName, 'agent set');
        System.assertEquals('HOME', res.templates[0].name, 'template set');
        System.assertEquals('https://link.com', res.link, 'link set');
    }
}
