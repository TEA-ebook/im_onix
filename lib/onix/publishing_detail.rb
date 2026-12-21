module ONIX

  class SalesOutlet < Subset
    attr_accessor :identifier, :name
    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("SalesOutletName")
            @name = t.text
          when tag_match("SalesOutletIdentifier")
            @identifier = Identifier.parse_identifier(t, "SalesOutlet")
        end
      end
    end
  end

  class SalesRestriction < Subset
    attr_accessor :type, :sales_outlets, :note, :start_date, :end_date

    def initialize
      @sales_outlets=[]
    end

    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("SalesRestrictionType")
            @type = SalesRestrictionType.from_code(t.text)
          when tag_match("SalesOutlet")
            @sales_outlets << SalesOutlet.from_xml(t)
          when tag_match("SalesRestrictionNote")
            @note = t.text
          when tag_match("StartDate")
            fmt=t["dateformat"] || "00"
            @start_date=ONIX::Helper.to_date(fmt,t.text)
          when tag_match("EndDate")
            fmt=t["dateformat"] || "00"
            @end_date=ONIX::Helper.to_date(fmt,t.text)
        end
      end
    end

  end

  class SalesRights < Subset
    attr_accessor :type, :territory, :sales_restrictions

    def initialize
      @sales_restrictions=[]
    end

    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("SalesRightsType")
            @type=SalesRightsType.from_code(t.text)
          when tag_match("Territory")
            @territory=Territory.from_xml(t)
          when tag_match("SalesRestriction")
            @sales_restrictions << SalesRestriction.from_xml(t)
        end
      end
    end
  end

  class SalesRestriction < Subset
    attr_accessor :type

    def parse(n)
      n.children.each do |t|
        case t.name
          when "SalesRestrictionType"
            @type = SalesRestrictionType.from_code(t.text)
        end
      end
    end

  end

  class PublishingDate < Subset
    attr_accessor :role, :date

    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("PublishingDateRole")
            @role=PublishingDateRole.from_code(t.text)
        end
      end

      @date=OnixDate.from_xml(n)
    end
  end

  class Publisher < Subset
    attr_accessor :name, :role,
                  :identifiers

    include GlnMethods

    def initialize
      @identifiers=[]
    end

    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("PublisherName")
            @name = t.text
          when tag_match("PublishingRole")
            @role = PublishingRole.from_code(t.text)
          when tag_match("PublisherIdentifier")
            @identifiers << Identifier.parse_identifier(t, "Publisher")
        end
      end
    end
  end

  # ONIX 3.1: contact for questions about the product, e.g. accessibility requests (role 01)
  class ProductContact < Subset
    attr_accessor :role, :identifiers, :name, :contact_name, :telephone_number, :email_address

    def initialize
      @identifiers = []
    end

    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("ProductContactRole")
            @role = ProductContactRole.from_code(t.text)
          when tag_match("ProductContactIdentifier")
            @identifiers << Identifier.parse_identifier(t, "ProductContact")
          when tag_match("ProductContactName")
            @name = t.text.strip
          when tag_match("ContactName")
            @contact_name = t.text.strip
          when tag_match("TelephoneNumber")
            @telephone_number = t.text.strip
          when tag_match("EmailAddress")
            @email_address = t.text.strip
        end
      end
    end
  end

  class PublishingDetail < Subset
    attr_accessor :status, :publishers, :imprints,
                  :sales_rights,
                  :publishing_dates,
                  :sales_restrictions,
                  :product_contacts,
                  :city,
                  :country

    def initialize
      @sales_rights=[]
      @publishing_dates=[]
      @publishers=[]
      @sales_restrictions=[]
      @product_contacts=[]
    end

    def publisher
      main_publishers = @publishers.select { |p| p.role.human=="Publisher" }
      return nil if main_publishers.empty?
      if main_publishers.length == 1
        main_publishers.first
      else
        raise ExpectsOneButHasSeveral, Publisher
      end
    end

    def imprint
      if @imprints.length > 0
        if @imprints.length==1
          @imprints.first
        else
          raise ExpectsOneButHasSeveral, Imprint
        end
      else
        nil
      end
    end

    def print_publication_date
      pub=@publishing_dates.find{|pd| pd.role.human=="PublicationDateOfPrintCounterpart"}
      return pub.date.date if pub
    end

    def publication_date
      pub=@publishing_dates.find{|pd| pd.role.human=="PublicationDate" or pd.role.human=="PublicationDateOfPrintCounterpart"}
      return pub.date.date if pub
    end

    def embargo_date
      pub=@publishing_dates.find{|pd| pd.role.human=="EmbargoDate"}
      return pub.date.date if pub
    end

    def preorder_embargo_date
      pub=@publishing_dates.find{|pd| pd.role.human=="PreorderEmbargoDate"}
      return pub.date.date if pub
    end

    def public_announcement_date
      pub=@publishing_dates.find{|pd| pd.role.human=="PublicAnnouncementDate"}
      return pub.date.date if pub
    end

    def sales_restrictions
      @sales_restrictions
    end

    def parse(n)
      n.children.each do |t|
        case t
          when tag_match("PublishingStatus")
            @status=PublishingStatus.from_code(t.text)
          when tag_match("SalesRights")
            @sales_rights << SalesRights.from_xml(t)
          when tag_match("PublishingDate")
            @publishing_dates << PublishingDate.from_xml(t)
          when tag_match("SalesRestriction")
            @sales_restrictions << SalesRestriction.from_xml(t)
          when tag_match("Publisher")
            @publishers << Publisher.from_xml(t)
          when tag_match("ProductContact")
            @product_contacts << ProductContact.from_xml(t)
          when tag_match("CityOfPublication")
            @city = t.text
          when tag_match("CountryOfPublication")
            @country = t.text
        end
      end

      @imprints = Imprint.parse_entities(n,"Imprint")
    end
  end
end
