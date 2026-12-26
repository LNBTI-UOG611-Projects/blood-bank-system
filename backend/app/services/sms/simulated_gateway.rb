module Sms
  # FR-38: the ONLY SMS gateway in this prototype. Nothing leaves the server, nothing costs money.
  # "delivered" here means "simulated delivered" (PRD glossary) and never a real SMS.
  #
  #   Sms::SimulatedGateway.deliver(phone: "0771234567", body: "…", attempt: 1)
  #   # => Result(ok: true,  status: "delivered", note: "Simulated delivery")
  #   # => Result(ok: false, status: "failed",    note: "Simulated network busy, retry later")
  #
  # Same input, same answer (no random numbers) so tests and demos always behave the same:
  #   a phone number ending in 9 fails on its FIRST attempt and is delivered on a retry.
  # That lets the demo show the "Retry failed" button working.
  module SimulatedGateway
    NAME = "Simulated".freeze
    Result = Struct.new(:ok, :status, :note, keyword_init: true)

    module_function

    def deliver(phone:, body:, attempt: 1)
      return Result.new(ok: false, status: "failed", note: "No phone number") if phone.to_s.strip.empty?
      return Result.new(ok: false, status: "failed", note: "Empty message") if body.to_s.strip.empty?

      if phone.to_s.end_with?("9") && attempt == 1
        Result.new(ok: false, status: "failed", note: "Simulated network busy, retry later")
      else
        Result.new(ok: true, status: "delivered", note: "Simulated delivery")
      end
    end
  end
end
