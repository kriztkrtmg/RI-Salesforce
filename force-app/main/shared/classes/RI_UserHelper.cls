public with sharing class RI_UserHelper {
    public static User getUserById(String userId) {
        List<User> users = UserSelector.getUserById( (Id)userId );
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    public static User getUserByUsername(String username) {
        List<User> users = UserSelector.getUserByUsername(username);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    public static User getUserByEmailAddress(String email) {
        List<User> users = UserSelector.getUserByEmailAddress(email);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    public static User getUserByMobilePhone(String formattedSMS) {
        List<User> users = UserSelector.getUserByMobilePhone(formattedSMS);
        if (users.size() == 0) {
            return null;
        }
        return users[0];
    }

    public class UserHelperException extends Exception {}
}