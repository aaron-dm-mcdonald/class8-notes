const invertBtn = document.getElementById("invert-btn");
const featureImg = document.getElementById("feature-img");
const imgCaption = document.getElementById("img-caption");

// 1. Flip the entire page between black-on-white and white-on-black
invertBtn.addEventListener("click", () => {
  const isInverted = document.body.classList.toggle("inverted");
  invertBtn.textContent = isInverted ? "Normal Colors" : "Invert Colors";
});

// 2. Click the photo to smoothly fade between B&W and full color
featureImg.addEventListener("click", () => {
  const inColor = featureImg.classList.toggle("color-mode");
  imgCaption.textContent = inColor
    ? "Click image for black & white"
    : "Click image to reveal color";
});
