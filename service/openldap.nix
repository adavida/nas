{
  config,
  pkgs,
  secrets,
  vars,
  ...
}:
let
  path = "/var/lib/openldap/data";
in
{
  networking.firewall.allowedTCPPorts = [
    636
  ];

  services.openldap = {
    enable = true;
    # mutableConfig = true;

    urlList = [
      "ldapi:///"
      "ldaps:///"
    ];

    settings = {
      attrs = {
        olcLogLevel = "conns config";

        olcTLSCACertificateFile = "${secrets}/certs/homeCA.crt";
        olcTLSCertificateFile = "${secrets}/certs/ldap.${vars.base_host}.crt";
        olcTLSCertificateKeyFile = "${secrets}/certs/ldap.${vars.base_host}.key";
        olcTLSCipherSuite = "HIGH:!aNULL:!3DES:!RC4:!MD5";
        olcTLSCRLCheck = "none";
        olcTLSVerifyClient = "never";
        olcTLSProtocolMin = "3.3";
      };

      children = {
        "cn=schema" = {
          includes = [
            "${pkgs.openldap}/etc/schema/core.ldif"
            "${pkgs.openldap}/etc/schema/cosine.ldif"
            "${pkgs.openldap}/etc/schema/inetorgperson.ldif"
            "${pkgs.openldap}/etc/schema/nis.ldif"
          ];

          # custom schema, loaded as cn={4}portail,cn=schema
          children."cn={4}portail".attrs = {
            objectClass = [ "olcSchemaConfig" ];
            cn = [ "{4}portail" ];
            olcAttributeTypes = [
              "( 1.3.6.1.4.1.99999.1.1 NAME 'portailAttr' DESC 'Portal packed attribute, label=value' EQUALITY caseIgnoreMatch SUBSTR caseIgnoreSubstringsMatch SYNTAX 1.3.6.1.4.1.1466.115.121.1.15{512} )"
              "( 1.3.6.1.4.1.99999.1.2 NAME 'city' DESC 'Portal attribute city' EQUALITY caseIgnoreMatch SUBSTR caseIgnoreSubstringsMatch SYNTAX 1.3.6.1.4.1.1466.115.121.1.15{512} )"
              "( 1.3.6.1.4.1.99999.1.3 NAME 'telephone' DESC 'Portal attribute telephone' EQUALITY caseIgnoreMatch SUBSTR caseIgnoreSubstringsMatch SYNTAX 1.3.6.1.4.1.1466.115.121.1.15{512} )"
              "( 1.3.6.1.4.1.99999.1.4 NAME 'website' DESC 'Portal attribute website' EQUALITY caseIgnoreMatch SUBSTR caseIgnoreSubstringsMatch SYNTAX 1.3.6.1.4.1.1466.115.121.1.15{512} )"
              "( 1.3.6.1.4.1.99999.1.5 NAME 'pronom' DESC 'Portal attribute pronouns' EQUALITY caseIgnoreMatch SUBSTR caseIgnoreSubstringsMatch SYNTAX 1.3.6.1.4.1.1466.115.121.1.15{512} )"
            ];
            olcObjectClasses = [
              "( 1.3.6.1.4.1.99999.2.1 NAME 'portailUser' DESC 'Auxiliary class carrying portal custom attributes' SUP top AUXILIARY MAY ( portailAttr $ city $ telephone $ website $ pronom ) )"
            ];
          };
        };

        "olcDatabase={1}mdb".attrs = {
          objectClass = [
            "olcDatabaseConfig"
            "olcMdbConfig"
          ];

          olcDatabase = "{1}mdb";
          olcDbDirectory = path;

          olcSuffix = vars.base_dn;

          # your admin account, do not use writeText on a production system
          olcRootDN = "cn=admin,${vars.base_dn}";
          olcRootPW.path = "${secrets}/olcRootPW.sha";

          olcAccess = [
            # custom access rules for userPassword attributes
            ''
              {0}to attrs=userPassword
                              by self write
                              by anonymous auth
                              by * none''

            # allow read on anything else
            ''
              {1}to *
              		            by self read
                              by * none''
          ];
        };

      };
    };
  };
}
