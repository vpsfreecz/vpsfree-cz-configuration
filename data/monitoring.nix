{
  teamRecipients = [
    "aither"
    "snajpa"
    "kerrycze"
  ];

  # Also mailed for Jitsi Meet alerts (type="meet-*"), in addition to team routing
  meetRecipients = [ "novmar" ];

  users = {
    aither = {
      email = "aither@havefun.cz";
      sms = {
        startTime = "07:00";
        endTime = "22:00";
      };
    };
    snajpa = {
      email = "snajpa@snajpa.net";
      sms = {
        startTime = "09:00";
        endTime = "23:00";
      };
    };
    kerrycze.email = "monitoring@kerrycze.net";
    novmar.email = "novotny@marnov.cz";
  };
}
