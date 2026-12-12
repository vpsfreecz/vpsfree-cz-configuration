{
  teamRecipients = [
    "aither"
    "snajpa"
    "kerrycze"
  ];

  # Additional recipients for the Meet mail route.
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
