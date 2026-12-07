class MunicipalitiesController < ApplicationController
  def index
    places = Municipality.search(params[:q]).map(&:to_place)
    render json: places.map { |place|
      {
        code: place.code,
        label: place.label,
        iss_percent: place.iss_rate && Municipality.percent_text(place.iss_rate),
        needs_rate: place.iss_rate.nil?
      }
    }
  end
end
