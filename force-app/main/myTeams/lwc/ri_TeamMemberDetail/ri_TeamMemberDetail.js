import { LightningElement, api } from 'lwc';

export default class Ri_TeamMemberDetail extends LightningElement {
    @api name;
    @api email;
}