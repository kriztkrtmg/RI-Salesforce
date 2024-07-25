/**
 * @description       : Data Model for VDoc Get File Room Response
 * @author            : ArijeetC
 * @group             : 
 * @last modified on  : 07-10-2024
**/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocGetFileRoomResponse extends RI_VDocApiResponse {
    public String roomId { get; set; }
    public String roomName { get; set; }
    public String roomPath { get; set; }
    public String status { get; set; }

    public RI_VDocGetFileRoomResponse ( String message, Integer statusCode) {
        super(message, statusCode);
    }

    public RI_VDocGetFileRoomResponse(String roomId, String roomName
            , String roomPath, String status, String message, Integer statusCode) {
        super(message, statusCode);
        this.roomId = roomId;
        this.roomName = roomName;
        this.roomPath = roomPath;
        this.status = status;
    }
}
